import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import 'package:share_plus/share_plus.dart';

import 'admin/vehicle_form_page.dart';
import 'chat_page.dart';
import 'model/kendaraan_model.dart';
import 'services/api_service.dart';
import 'services/favorite_store.dart';
import 'services/session_service.dart';
import 'theme/app_theme.dart';
import 'widgets/common.dart';

class DetailPage extends StatefulWidget {
  final Kendaraan kendaraan;

  const DetailPage({super.key, required this.kendaraan});

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  late Kendaraan _k;
  final PageController _pageController = PageController();

  int _imageIndex = 0;
  bool _changed = false; // memberi tahu halaman sebelumnya untuk refresh

  bool get _isStaff => Session.instance.isStaff;

  @override
  void initState() {
    super.initState();
    _k = widget.kendaraan;
    _refresh();
    FavoriteStore.instance.ids.addListener(_onFavoriteChanged);
  }

  @override
  void dispose() {
    FavoriteStore.instance.ids.removeListener(_onFavoriteChanged);
    _pageController.dispose();
    super.dispose();
  }

  // Ambil data terbaru (admin/owner juga menerima nomor mesin, rangka, plat)
  Future<void> _refresh() async {
    final id = _k.id;
    if (id == null) return;

    try {
      final response = await ApiService.instance.getVehicle(id);
      final data = response.data['data'];

      if (data is Map && mounted) {
        setState(() {
          _k = Kendaraan.fromJson(Map<String, dynamic>.from(data));
        });
      }
    } catch (_) {
      // Tetap tampilkan data dari daftar
    }
  }

  void _onFavoriteChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _toggleFavorit() async {
    final id = _k.id;
    if (id == null) return;

    final error = await FavoriteStore.instance.toggle(id);

    if (error != null && mounted) {
      showSnack(context, error, error: true);
    }
  }

  Future<void> _share() async {
    final text =
        '${_k.nama}\n'
        'Harga: ${_k.hargaFormat}\n'
        'Tahun: ${_k.tahun} | ${_k.kilometer} | ${_k.transmisi}\n'
        'Bahan bakar: ${_k.bahanBakar}\n\n'
        'Dibagikan melalui aplikasi SecondHand.';

    await SharePlus.instance.share(
      ShareParams(title: 'Bagikan Kendaraan', text: text),
    );
  }

  void _openFullImage(String url) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: AppColors.canvas,
          appBar: AppBar(backgroundColor: AppColors.canvas),
          body: PhotoView(
            imageProvider: NetworkImage(url),
            backgroundDecoration: BoxDecoration(color: AppColors.canvas),
          ),
        ),
      ),
    );
  }

  void _openChat() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatPage(
          vehicleName: _k.nama,
          initialMessage:
              'Halo, saya tertarik dengan ${_k.nama} (${_k.tahun}) '
              'seharga ${_k.hargaFormat}. Apakah unit ini masih tersedia?',
        ),
      ),
    );
  }

  Future<void> _bookTestDrive() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
      ),
      builder: (_) => _TestDriveSheet(kendaraan: _k),
    );

    if (result == true && mounted) {
      showSnack(
        context,
        'Pengajuan test drive terkirim. Admin akan mengonfirmasi jadwal Anda.',
      );
    }
  }

  Future<void> _edit() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => VehicleFormPage(kendaraan: _k)),
    );

    if (changed == true) {
      _changed = true;
      _refresh();
    }
  }

  Future<void> _changeStatus(String status) async {
    try {
      await ApiService.instance.updateVehicle(_k.id!, {'status': status});

      _changed = true;
      await _refresh();

      if (!mounted) return;
      showSnack(context, 'Status diubah menjadi ${statusLabelOf(status)}');
    } catch (error) {
      if (!mounted) return;
      showSnack(context, ApiService.errorMessage(error), error: true);
    }
  }

  Future<void> _delete() async {
    final ok = await confirmDialog(
      context,
      title: 'Hapus unit?',
      message: '${_k.nama} akan dihapus dari katalog.',
      confirmLabel: 'Hapus',
      danger: true,
    );

    if (!ok || !mounted) return;

    try {
      await ApiService.instance.deleteVehicle(_k.id!);

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      showSnack(context, ApiService.errorMessage(error), error: true);
    }
  }

  Widget _gallery() {
    final images = _k.daftarGambar;

    return AspectRatio(
      aspectRatio: 16 / 10,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (images.isEmpty)
            const NetImage('')
          else
            PageView.builder(
              controller: _pageController,
              itemCount: images.length,
              onPageChanged: (i) => setState(() => _imageIndex = i),
              itemBuilder: (_, i) => GestureDetector(
                onTap: () => _openFullImage(images[i].url),
                child: NetImage(images[i].url),
              ),
            ),
          if (images.length > 1)
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(images.length, (i) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _imageIndex ? 22 : 8,
                    height: 4,
                    decoration: BoxDecoration(
                      color: i == _imageIndex
                          ? AppColors.gold
                          : AppColors.textPrimary.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  Widget _specTable(List<MapEntry<String, String>> rows) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            Container(
              color: i.isOdd ? AppColors.surfaceElevated.withValues(alpha: 0.5) : Colors.transparent,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Text(
                      rows[i].key,
                      style: AppText.body(13, color: AppColors.textSecondary),
                    ),
                  ),
                  Expanded(
                    flex: 6,
                    child: Text(
                      rows[i].value.isEmpty ? '-' : rows[i].value,
                      textAlign: TextAlign.right,
                      style: AppText.body(14, weight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _staffPanel() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.hairlineGoldStrong),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.admin_panel_settings_outlined,
                  size: 18, color: AppColors.gold),
              const SizedBox(width: 8),
              Text('PANEL ${Session.instance.current?.roleLabel.toUpperCase() ?? 'ADMIN'}',
                  style: AppText.label(color: AppColors.gold)),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _edit,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit Unit & Foto'),
              ),
              for (final s in const ['available', 'reserved', 'sold'])
                if (_k.status != s)
                  OutlinedButton(
                    onPressed: () => _changeStatus(s),
                    child: Text('Tandai ${statusLabelOf(s)}'),
                  ),
              OutlinedButton.icon(
                onPressed: _delete,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: BorderSide(color: AppColors.error),
                ),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Hapus'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final specs = <MapEntry<String, String>>[
      MapEntry('Merek', _k.merek),
      MapEntry('Model', _k.namaModel),
      MapEntry('Kategori', _k.kategori),
      MapEntry('Tahun', _k.tahun),
      MapEntry('Jarak tempuh', _k.kilometer),
      MapEntry('Transmisi', _k.transmisi),
      MapEntry('Bahan bakar', _k.bahanBakar),
      MapEntry('Warna', _k.warna),
      MapEntry(
        'Kapasitas mesin',
        _k.kapasitasMesin > 0 ? '${_k.kapasitasMesin} cc' : '',
      ),
      MapEntry('Kondisi', _k.kondisiLabel),
      if (_isStaff) ...[
        MapEntry('Plat nomor', _k.platNomor),
        MapEntry('Nomor mesin', _k.nomorMesin),
        MapEntry('Nomor rangka', _k.nomorRangka),
      ],
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_k.kode.isEmpty ? 'Detail Unit' : _k.kode, style: AppText.label()),
          actions: [
            IconButton(
              tooltip: 'Wishlist',
              onPressed: _toggleFavorit,
              icon: Icon(
                FavoriteStore.instance.contains(_k.id)
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: FavoriteStore.instance.contains(_k.id)
                    ? AppColors.gold
                    : null,
              ),
            ),
            IconButton(
              tooltip: 'Bagikan',
              onPressed: _share,
              icon: const Icon(Icons.ios_share_rounded),
            ),
          ],
        ),
        bottomNavigationBar: _isStaff
            ? null
            : SafeArea(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border(top: BorderSide(color: AppColors.hairlineGold)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: AppColors.isDark ? 0.85 : 0.12),
                        blurRadius: 48,
                        spreadRadius: -12,
                        offset: Offset(0, -24),
                      ),
                    ],
                  ),
                  child: Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final chatButton = OutlinedButton.icon(
                            onPressed: _openChat,
                            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                            label: const Text('Chat Admin'),
                          );
                          final bookingButton = FilledButton.icon(
                            onPressed: _k.tersedia ? _bookTestDrive : null,
                            icon: const Icon(Icons.event_available_rounded, size: 18),
                            label: Text(
                              _k.tersedia ? 'Booking Test Drive' : _k.statusLabel,
                            ),
                          );

                          if (constraints.maxWidth < 380) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                chatButton,
                                const SizedBox(height: 8),
                                bookingButton,
                              ],
                            );
                          }

                          return Row(
                            children: [
                              Expanded(child: chatButton),
                              const SizedBox(width: 12),
                              Expanded(flex: 2, child: bookingButton),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
        body: RefreshIndicator(
          color: AppColors.gold,
          backgroundColor: AppColors.surfaceElevated,
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _gallery(),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                MicroBadge(
                                  _k.statusLabel,
                                  color: statusColor(_k.status),
                                ),
                                MicroBadge(
                                  _k.kondisiLabel,
                                  icon: Icons.verified_outlined,
                                ),
                                if (_k.unggulan)
                                  const MicroBadge('Unggulan', icon: Icons.star_outline_rounded),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(_k.nama, style: AppText.display(30)),
                            const SizedBox(height: 10),
                            Text(_k.hargaFormat, style: AppText.price(size: 28)),
                            const SizedBox(height: 26),
                            if (_isStaff) ...[
                              _staffPanel(),
                              const SizedBox(height: 26),
                            ],
                            const SectionLabel('Spesifikasi teknis'),
                            const SizedBox(height: 10),
                            _specTable(specs),
                            const SizedBox(height: 26),
                            const SectionLabel('Deskripsi'),
                            const SizedBox(height: 10),
                            Text(
                              _k.deskripsi.isEmpty
                                  ? 'Hubungi showroom untuk informasi kondisi, kelengkapan, dan jadwal pengecekan unit.'
                                  : _k.deskripsi,
                              style: AppText.body(
                                15,
                                color: AppColors.textSecondary,
                                height: 1.7,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Bottom sheet booking test drive
class _TestDriveSheet extends StatefulWidget {
  final Kendaraan kendaraan;

  const _TestDriveSheet({required this.kendaraan});

  @override
  State<_TestDriveSheet> createState() => _TestDriveSheetState();
}

class _TestDriveSheetState extends State<_TestDriveSheet> {
  final TextEditingController _notes = TextEditingController();

  DateTime _date = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _start = const TimeOfDay(hour: 10, minute: 0);
  bool _loading = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  String get _dateText => '${_date.year}-${_two(_date.month)}-${_two(_date.day)}';

  String _timeText(TimeOfDay t) => '${_two(t.hour)}:${_two(t.minute)}';

  // Durasi test drive tetap 1 jam
  TimeOfDay get _end => TimeOfDay(hour: _start.hour + 1, minute: _start.minute);

  Future<void> _pickDate() async {
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 60)),
    );

    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _start);

    if (picked != null) setState(() => _start = picked);
  }

  Future<void> _submit() async {
    if (_start.hour >= 23) {
      showSnack(context, 'Jam mulai maksimal pukul 22:59', error: true);
      return;
    }

    setState(() => _loading = true);

    try {
      await ApiService.instance.createTestDrive(
        vehicleId: widget.kendaraan.id!,
        date: _dateText,
        startTime: _timeText(_start),
        endTime: _timeText(_end),
        notes: _notes.text.trim(),
      );

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      showSnack(context, ApiService.errorMessage(error), error: true);
    }
  }

  Widget _field(String label, String value, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: AppColors.hairlineStrong),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.gold),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label.toUpperCase(), style: AppText.label()),
                  const SizedBox(height: 2),
                  Text(value, style: AppText.body(14, weight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        22,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Booking Test Drive', style: AppText.display(22, weight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(widget.kendaraan.nama, style: AppText.body(14, color: AppColors.textMuted)),
            const SizedBox(height: 18),
            _field('Tanggal', _dateText, Icons.calendar_today_outlined, _pickDate),
            const SizedBox(height: 10),
            _field(
              'Jam (durasi 1 jam)',
              '${_timeText(_start)} - ${_timeText(_end)}',
              Icons.schedule_rounded,
              _pickTime,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _notes,
              maxLines: 3,
              maxLength: 500,
              decoration: const InputDecoration(
                hintText: 'Catatan untuk admin (opsional)',
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.canvas,
                        ),
                      )
                    : const Text('Ajukan Test Drive'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
