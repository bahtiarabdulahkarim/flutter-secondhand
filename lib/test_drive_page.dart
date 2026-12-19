import 'package:flutter/material.dart';

import 'services/api_service.dart';
import 'services/session_service.dart';
import 'theme/app_theme.dart';
import 'widgets/common.dart';

// Customer: riwayat test drive miliknya. Admin/owner: semua pengajuan + aksi setujui/tolak/selesai.
class TestDrivePage extends StatefulWidget {
  const TestDrivePage({super.key});

  @override
  State<TestDrivePage> createState() => _TestDrivePageState();
}

class _TestDrivePageState extends State<TestDrivePage> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;
  String _filter = '';

  bool get _isStaff => Session.instance.isStaff;

  static const Map<String, String> _statusLabel = {
    'pending': 'Menunggu',
    'approved': 'Disetujui',
    'rejected': 'Ditolak',
    'completed': 'Selesai',
    'cancelled': 'Dibatalkan',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await ApiService.instance.getTestDrives(status: _filter);
      final List<dynamic> data = response.data['data'] ?? [];

      if (!mounted) return;

      setState(() {
        _items = data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = ApiService.errorMessage(error);
      });
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'approved':
      case 'completed':
        return AppColors.success;
      case 'rejected':
      case 'cancelled':
        return AppColors.error;
      default:
        return AppColors.goldLight;
    }
  }

  String _dateText(dynamic iso) {
    final text = iso?.toString() ?? '';

    return text.length >= 10 ? text.substring(0, 10) : text;
  }

  // Waktu dari backend berbentuk ISO 1970-01-01THH:mm:ss.000Z
  String _timeText(dynamic iso) {
    final text = iso?.toString() ?? '';

    return text.length >= 16 ? text.substring(11, 16) : text;
  }

  Future<void> _setStatus(Map<String, dynamic> item, String status) async {
    try {
      await ApiService.instance.updateTestDriveStatus(item['id'].toString(), status);

      if (!mounted) return;

      showSnack(context, 'Status diubah menjadi ${_statusLabel[status] ?? status}');
      _load();
    } catch (error) {
      if (!mounted) return;
      showSnack(context, ApiService.errorMessage(error), error: true);
    }
  }

  Future<void> _cancel(Map<String, dynamic> item) async {
    final ok = await confirmDialog(
      context,
      title: 'Batalkan test drive?',
      message: 'Pengajuan ini akan dibatalkan.',
      confirmLabel: 'Batalkan',
      danger: true,
    );

    if (ok) _setStatus(item, 'cancelled');
  }

  Widget _actions(Map<String, dynamic> item) {
    final status = item['status']?.toString() ?? '';

    if (_isStaff) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (status == 'pending') ...[
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 38)),
              onPressed: () => _setStatus(item, 'approved'),
              child: const Text('Setujui'),
            ),
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
              onPressed: () => _setStatus(item, 'rejected'),
              child: const Text('Tolak'),
            ),
          ],
          if (status == 'approved')
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 38)),
              onPressed: () => _setStatus(item, 'completed'),
              child: const Text('Tandai selesai'),
            ),
        ],
      );
    }

    if (status == 'pending' || status == 'approved') {
      return OutlinedButton(
        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
        onPressed: () => _cancel(item),
        child: const Text('Batalkan'),
      );
    }

    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isStaff ? 'Pengajuan Test Drive' : 'Test Drive Saya')),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                for (final entry in {'': 'Semua', ..._statusLabel}.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(entry.value),
                      selected: _filter == entry.key,
                      onSelected: (_) {
                        setState(() => _filter = entry.key);
                        _load();
                      },
                      labelStyle: AppText.body(
                        13,
                        color: _filter == entry.key ? AppColors.goldLight : AppColors.textMuted,
                      ),
                      side: BorderSide(
                        color: _filter == entry.key ? AppColors.gold : AppColors.hairline,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? EmptyState(
                        icon: Icons.cloud_off_rounded,
                        title: 'Gagal memuat data',
                        message: _error,
                        action: FilledButton(onPressed: _load, child: const Text('Coba Lagi')),
                      )
                    : _items.isEmpty
                        ? const EmptyState(
                            icon: Icons.event_busy_outlined,
                            title: 'Belum ada test drive',
                            message: 'Ajukan test drive dari halaman detail kendaraan.',
                          )
                        : RefreshIndicator(
                            color: AppColors.gold,
                            backgroundColor: AppColors.surfaceElevated,
                            onRefresh: _load,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                              itemCount: _items.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final item = _items[index];
                                final vehicle = item['vehicles'] is Map
                                    ? Map<String, dynamic>.from(item['vehicles'] as Map)
                                    : <String, dynamic>{};
                                final customer = item['users_test_drives_user_idTousers'] is Map
                                    ? Map<String, dynamic>.from(
                                        item['users_test_drives_user_idTousers'] as Map,
                                      )
                                    : <String, dynamic>{};
                                final status = item['status']?.toString() ?? '';
                                final customerName = customer['full_name']?.toString() ?? '-';
                                final customerContact =
                                    customer['phone']?.toString() ??
                                    customer['email']?.toString() ??
                                    '';

                                return HairlineCard(
                                  child: LayoutBuilder(
                                    builder: (context, constraints) {
                                      final compact = constraints.maxWidth < 420;
                                      final heading = Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            vehicle['title']?.toString() ?? 'Kendaraan',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppText.display(17, weight: FontWeight.w600),
                                          ),
                                          if (compact) ...[
                                            const SizedBox(height: 8),
                                            MicroBadge(
                                              _statusLabel[status] ?? status,
                                              color: _statusColor(status),
                                            ),
                                          ],
                                        ],
                                      );

                                      return Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          if (compact)
                                            heading
                                          else
                                            Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Expanded(child: heading),
                                                const SizedBox(width: 8),
                                                MicroBadge(
                                                  _statusLabel[status] ?? status,
                                                  color: _statusColor(status),
                                                ),
                                              ],
                                            ),
                                          const SizedBox(height: 12),
                                          Wrap(
                                            crossAxisAlignment: WrapCrossAlignment.center,
                                            spacing: 8,
                                            runSpacing: 6,
                                            children: [
                                              Icon(
                                                Icons.calendar_today_outlined,
                                                size: 16,
                                                color: AppColors.gold,
                                              ),
                                              Text(
                                                '${_dateText(item['scheduled_date'])}  |  '
                                                '${_timeText(item['start_time'])} - '
                                                '${_timeText(item['end_time'])}',
                                                style: AppText.body(13),
                                              ),
                                            ],
                                          ),
                                          if (_isStaff && customer.isNotEmpty) ...[
                                            const SizedBox(height: 8),
                                            Text(
                                              customerName,
                                              softWrap: true,
                                              style: AppText.body(
                                                13,
                                                color: AppColors.textPrimary,
                                                weight: FontWeight.w600,
                                              ),
                                            ),
                                            if (customerContact.isNotEmpty)
                                              Text(
                                                customerContact,
                                                softWrap: true,
                                                style: AppText.body(
                                                  13,
                                                  color: AppColors.textMuted,
                                                ),
                                              ),
                                          ],
                                          if ((item['customer_notes']?.toString() ?? '')
                                              .isNotEmpty) ...[
                                            const SizedBox(height: 8),
                                            Text(
                                              'Catatan: ${item['customer_notes']}',
                                              softWrap: true,
                                              style: AppText.body(
                                                13,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                          const SizedBox(height: 12),
                                          _actions(item),
                                        ],
                                      );
                                    },
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
