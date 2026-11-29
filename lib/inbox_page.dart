import 'dart:async';

import 'package:flutter/material.dart';

import 'chat_page.dart';
import 'services/api_service.dart';
import 'theme/app_theme.dart';
import 'widgets/common.dart';

// Kotak masuk chat untuk admin / owner
class InboxPage extends StatefulWidget {
  const InboxPage({super.key});

  @override
  State<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends State<InboxPage> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  bool _archived = false;
  String? _error;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _load(silent: true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final response = await ApiService.instance.getConversations(archived: _archived);
      final List<dynamic> data = response.data['data'] ?? [];

      if (!mounted) return;

      setState(() {
        _items = data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _loading = false;
      });
    } catch (error) {
      if (!mounted || silent) return;

      setState(() {
        _loading = false;
        _error = ApiService.errorMessage(error);
      });
    }
  }

  String _preview(Map<String, dynamic> item) {
    final last = item['last_message'];

    if (last is! Map) return 'Belum ada pesan';
    if (last['is_deleted'] == true) return 'Pesan dihapus';
    if (last['message_type'] == 'image') return 'Foto';

    return last['message_content']?.toString() ?? '';
  }

  String _timeText(dynamic iso) {
    final date = DateTime.tryParse(iso?.toString() ?? '')?.toLocal();

    if (date == null) return '';

    final now = DateTime.now();
    final sameDay = now.year == date.year && now.month == date.month && now.day == date.day;

    if (sameDay) {
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    }

    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
  }

  Future<void> _archive(Map<String, dynamic> item) async {
    try {
      await ApiService.instance.dio.patch(
        '/api/v1/chat/conversations/${item['id']}/archive',
        data: {'archived': !_archived},
      );

      if (!mounted) return;

      showSnack(context, _archived ? 'Percakapan diaktifkan kembali' : 'Percakapan diarsipkan');
      _load();
    } catch (error) {
      if (!mounted) return;
      showSnack(context, ApiService.errorMessage(error), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_archived ? 'Chat Diarsipkan' : 'Kotak Masuk'),
        actions: [
          IconButton(
            tooltip: _archived ? 'Lihat chat aktif' : 'Lihat arsip',
            onPressed: () {
              setState(() => _archived = !_archived);
              _load();
            },
            icon: Icon(_archived ? Icons.inbox_outlined : Icons.archive_outlined),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? EmptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Gagal memuat percakapan',
              message: _error,
              action: FilledButton(onPressed: _load, child: const Text('Coba Lagi')),
            )
          : _items.isEmpty
          ? const EmptyState(
              icon: Icons.inbox_outlined,
              title: 'Belum ada percakapan',
              message: 'Pesan dari customer akan muncul di sini.',
            )
          : RefreshIndicator(
              color: AppColors.gold,
              backgroundColor: AppColors.surfaceElevated,
              onRefresh: _load,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = _items[index];
                  final customer = item['customer'] is Map
                      ? Map<String, dynamic>.from(item['customer'] as Map)
                      : <String, dynamic>{};
                  final name = customer['full_name']?.toString() ?? 'Customer';
                  final unread = int.tryParse('${item['unread_count'] ?? 0}') ?? 0;

                  return HairlineCard(
                    borderColor: unread > 0 ? AppColors.hairlineGoldStrong : AppColors.hairline,
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatPage(
                            conversationId: item['id'].toString(),
                            title: name,
                          ),
                        ),
                      );
                      _load(silent: true);
                    },
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppColors.goldTint,
                          child: Text(
                            name.isEmpty ? '?' : name[0].toUpperCase(),
                            style: AppText.display(16, color: AppColors.gold),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.body(15, weight: FontWeight.w700),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _preview(item),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.body(
                                  13,
                                  color: unread > 0 ? AppColors.textPrimary : AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              _timeText(item['last_message_at']),
                              style: AppText.body(11, color: AppColors.textMuted),
                            ),
                            const SizedBox(height: 6),
                            if (unread > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.gold,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '$unread',
                                  style: AppText.body(11, weight: FontWeight.w700, color: AppColors.canvas),
                                ),
                              ),
                          ],
                        ),
                        PopupMenuButton<String>(
                          color: AppColors.surfaceElevated,
                          onSelected: (_) => _archive(item),
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'archive',
                              child: Text(_archived ? 'Aktifkan kembali' : 'Arsipkan'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
    );
  }
}
