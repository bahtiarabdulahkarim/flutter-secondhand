import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'services/api_service.dart';
import 'services/session_service.dart';
import 'theme/app_theme.dart';
import 'widgets/common.dart';

// Chat customer <-> admin (REST + polling).
// - Customer: ChatPage() -> percakapan dibuat/diambil otomatis.
// - Staff: ChatPage(conversationId: ..., title: nama customer) dari InboxPage.
class ChatPage extends StatefulWidget {
  final String? vehicleName;
  final String? initialMessage;
  final String? conversationId;
  final String? title;

  const ChatPage({
    super.key,
    this.vehicleName,
    this.initialMessage,
    this.conversationId,
    this.title,
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> with WidgetsBindingObserver {
  static const Duration _pollInterval = Duration(seconds: 4);

  final TextEditingController _input = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  final List<Map<String, dynamic>> _messages = []; // urut lama -> baru
  String? _conversationId;
  Timer? _timer;

  bool _loading = true;
  bool _sending = false;
  bool _loadingOlder = false;
  bool _hasMore = false;
  bool _polling = false;
  String? _error;

  String get _myId => Session.instance.current?.id ?? '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    if (widget.initialMessage != null) {
      _input.text = widget.initialMessage!;
    }

    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _input.dispose();
    super.dispose();
  }

  // Hentikan polling saat aplikasi di background
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startTimer();
      _poll();
    } else {
      _timer?.cancel();
    }
  }

  Future<void> _start() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      var id = widget.conversationId;

      if (id == null) {
        final response = await ApiService.instance.openConversation();
        id = response.data['data']['id'].toString();
      }

      _conversationId = id;

      final response = await ApiService.instance.getMessages(id);
      final List<dynamic> data = response.data['data'] ?? [];

      if (!mounted) return;

      setState(() {
        _messages
          ..clear()
          ..addAll(data.map((e) => Map<String, dynamic>.from(e as Map)));
        _hasMore = response.data['has_more'] == true;
        _loading = false;
      });

      _markRead();
      _startTimer();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = ApiService.errorMessage(error);
      });
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(_pollInterval, (_) => _poll());
  }

  Future<void> _poll() async {
    final id = _conversationId;

    if (id == null || _polling || !mounted) return;

    _polling = true;

    try {
      final lastId = _messages.isNotEmpty ? _messages.last['id'].toString() : null;

      final response = await ApiService.instance.getMessages(id, afterId: lastId);
      final List<dynamic> data = response.data['data'] ?? [];

      if (!mounted || data.isEmpty) return;

      final incoming = _appendNew(
        data.map((e) => Map<String, dynamic>.from(e as Map)).toList(),
      );

      if (incoming) _markRead();
    } catch (_) {
      // Polling gagal diam-diam, akan dicoba lagi pada siklus berikutnya
    } finally {
      _polling = false;
    }
  }

  // Menambahkan pesan baru tanpa duplikat. Mengembalikan true jika ada pesan dari lawan bicara.
  bool _appendNew(List<Map<String, dynamic>> fresh) {
    final known = _messages.map((m) => m['id'].toString()).toSet();
    var fromOther = false;

    setState(() {
      for (final m in fresh) {
        if (known.contains(m['id'].toString())) continue;

        _messages.add(m);

        if (m['sender_id']?.toString() != _myId) fromOther = true;
      }
    });

    return fromOther;
  }

  Future<void> _markRead() async {
    final id = _conversationId;
    if (id == null) return;

    try {
      await ApiService.instance.markConversationRead(id);
    } catch (_) {}
  }

  Future<void> _loadOlder() async {
    final id = _conversationId;

    if (id == null || _messages.isEmpty || _loadingOlder) return;

    setState(() => _loadingOlder = true);

    try {
      final response = await ApiService.instance.getMessages(
        id,
        beforeId: _messages.first['id'].toString(),
      );

      final List<dynamic> data = response.data['data'] ?? [];

      if (!mounted) return;

      setState(() {
        _messages.insertAll(
          0,
          data.map((e) => Map<String, dynamic>.from(e as Map)),
        );
        _hasMore = response.data['has_more'] == true;
        _loadingOlder = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadingOlder = false);
      showSnack(context, ApiService.errorMessage(error), error: true);
    }
  }

  Future<void> _send() async {
    final id = _conversationId;
    final text = _input.text.trim();

    if (id == null || text.isEmpty || _sending) return;

    setState(() => _sending = true);

    try {
      final response = await ApiService.instance.sendMessage(id, text);

      if (!mounted) return;

      _input.clear();
      _appendNew([Map<String, dynamic>.from(response.data['data'] as Map)]);
    } catch (error) {
      if (!mounted) return;
      showSnack(context, ApiService.errorMessage(error), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendImage() async {
    final id = _conversationId;

    if (id == null || _sending) return;

    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );

    if (file == null || !mounted) return;

    setState(() => _sending = true);

    try {
      final response = await ApiService.instance.sendImageMessage(id, file);

      if (!mounted) return;

      _appendNew([Map<String, dynamic>.from(response.data['data'] as Map)]);
    } catch (error) {
      if (!mounted) return;
      showSnack(context, ApiService.errorMessage(error), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _deleteMessage(Map<String, dynamic> message) async {
    final isMine = message['sender_id']?.toString() == _myId;

    if (!isMine && !Session.instance.isStaff) return;
    if (message['is_deleted'] == true) return;

    final ok = await confirmDialog(
      context,
      title: 'Hapus pesan?',
      message: 'Pesan ini akan dihapus untuk semua orang.',
      confirmLabel: 'Hapus',
      danger: true,
    );

    if (!ok || !mounted) return;

    try {
      await ApiService.instance.deleteMessage(message['id'].toString());

      if (!mounted) return;

      setState(() {
        message['is_deleted'] = true;
        message['message_content'] = null;
        message['attachments'] = [];
      });
    } catch (error) {
      if (!mounted) return;
      showSnack(context, ApiService.errorMessage(error), error: true);
    }
  }

  String _time(dynamic iso) {
    final date = DateTime.tryParse(iso?.toString() ?? '')?.toLocal();

    if (date == null) return '';

    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  void _openImage(String url) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: AppColors.canvas,
        insetPadding: const EdgeInsets.all(12),
        child: InteractiveViewer(child: NetImage(url, fit: BoxFit.contain)),
      ),
    );
  }

  Widget _bubble(Map<String, dynamic> m) {
    final isMine = m['sender_id']?.toString() == _myId;
    final deleted = m['is_deleted'] == true;
    final sender = m['sender'] is Map ? Map<String, dynamic>.from(m['sender'] as Map) : null;

    final attachments = (m['attachments'] as List<dynamic>?) ?? [];
    final imageUrl = attachments.isNotEmpty
        ? (attachments.first as Map)['file_url']?.toString() ?? ''
        : '';

    final content = m['message_content']?.toString() ?? '';

    final textColor = isMine ? AppColors.canvas : AppColors.textPrimary;

    // Lebar bubble dibatasi agar tidak melebar penuh di layar besar (web)
    final screenWidth = MediaQuery.of(context).size.width;
    final maxBubbleWidth = screenWidth * 0.78 > 460 ? 460.0 : screenWidth * 0.78;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: () => _deleteMessage(m),
        child: Container(
          constraints: BoxConstraints(maxWidth: maxBubbleWidth),
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.fromLTRB(12, 9, 12, 7),
          decoration: BoxDecoration(
            color: isMine ? AppColors.gold : AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isMine ? AppColors.gold : AppColors.hairlineStrong,
            ),
          ),
          // IntrinsicWidth: bubble selebar isi pesan, bukan selebar maksimum
          child: IntrinsicWidth(
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isMine && sender != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    (sender['full_name']?.toString() ?? '').toUpperCase(),
                    style: AppText.label(color: AppColors.gold),
                  ),
                ),
              if (deleted)
                Text(
                  'Pesan ini telah dihapus',
                  style: AppText.body(13, color: AppColors.textMuted)
                      .copyWith(fontStyle: FontStyle.italic),
                )
              else ...[
                if (imageUrl.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: GestureDetector(
                      onTap: () => _openImage(imageUrl),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        // Gambar ditampilkan utuh (tidak dipotong), ukuran dibatasi
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: 280,
                            maxHeight: 340,
                          ),
                          child: NetImage(imageUrl, fit: BoxFit.contain),
                        ),
                      ),
                    ),
                  ),
                if (content.isNotEmpty)
                  Text(content, style: AppText.body(14.5, color: textColor)),
              ],
              const SizedBox(height: 3),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  _time(m['sent_at']),
                  style: AppText.body(
                    10,
                    color: isMine
                        ? AppColors.canvas.withValues(alpha: 0.65)
                        : AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          ),
        ),
      ),
    );
  }

  Widget _inputBar() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.hairline)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            IconButton(
              tooltip: 'Kirim foto',
              onPressed: _sending ? null : _sendImage,
              icon: const Icon(Icons.image_outlined),
            ),
            Expanded(
              child: TextField(
                controller: _input,
                minLines: 1,
                maxLines: 5,
                maxLength: 2000,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Ketik pesan...',
                  counterText: '',
                  contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _sending ? null : _send,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.gold,
                foregroundColor: AppColors.canvas,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              ),
              icon: _sending
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.canvas,
                      ),
                    )
                  : const Icon(Icons.send_rounded, size: 20),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isStaffView = widget.conversationId != null;
    final title = widget.title ?? (isStaffView ? 'Customer' : 'Admin SecondHand');

    final reversed = _messages.reversed.toList();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.goldTint,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppColors.hairlineGoldStrong),
              ),
              child: Icon(
                isStaffView ? Icons.person_outline_rounded : Icons.storefront_rounded,
                color: AppColors.gold,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(15, weight: FontWeight.w700),
                  ),
                  Text(
                    widget.vehicleName != null
                        ? 'Tentang ${widget.vehicleName}'
                        : 'Balasan biasanya dalam beberapa jam',
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(11, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? EmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: 'Chat tidak dapat dimuat',
                    message: _error,
                    action: FilledButton(
                      onPressed: _start,
                      child: const Text('Coba Lagi'),
                    ),
                  )
                : reversed.isEmpty
                ? const EmptyState(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'Belum ada pesan',
                    message: 'Tanyakan stok, harga, atau jadwal test drive.',
                  )
                : ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                    itemCount: reversed.length + (_hasMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == reversed.length) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Center(
                            child: TextButton(
                              onPressed: _loadingOlder ? null : _loadOlder,
                              child: Text(
                                _loadingOlder ? 'Memuat...' : 'Muat pesan sebelumnya',
                              ),
                            ),
                          ),
                        );
                      }

                      return _bubble(reversed[index]);
                    },
                  ),
          ),
          if (!_loading && _error == null) _inputBar(),
        ],
      ),
        ),
      ),
    );
  }
}
