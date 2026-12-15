import 'package:flutter/material.dart';

import 'services/api_service.dart';
import 'theme/app_theme.dart';
import 'widgets/common.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;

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
      final response = await ApiService.instance.getNotifications();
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

  IconData _icon(String type) {
    switch (type) {
      case 'transaction':
        return Icons.receipt_long_outlined;
      case 'payment':
        return Icons.payments_outlined;
      case 'test_drive':
        return Icons.directions_car_outlined;
      case 'chat':
        return Icons.chat_bubble_outline_rounded;
      default:
        return Icons.notifications_none_rounded;
    }
  }

  String _date(dynamic iso) {
    final d = DateTime.tryParse(iso?.toString() ?? '')?.toLocal();

    if (d == null) return '';

    String two(int n) => n.toString().padLeft(2, '0');

    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }

  Future<void> _markRead(Map<String, dynamic> item) async {
    if (item['is_read'] == true) return;

    final previousValue = item['is_read'];
    final notificationId = item['id']?.toString();

    if (notificationId == null || notificationId.isEmpty) {
      showSnack(context, 'ID notifikasi tidak valid', error: true);
      return;
    }

    setState(() => item['is_read'] = true);

    try {
      await ApiService.instance.markNotificationRead(notificationId);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        if (_items.contains(item)) {
          item['is_read'] = previousValue;
        }
      });
      showSnack(context, ApiService.errorMessage(error), error: true);
    }
  }

  Future<void> _markAll() async {
    try {
      await ApiService.instance.markAllNotificationsRead();

      if (!mounted) return;

      setState(() {
        for (final item in _items) {
          item['is_read'] = true;
        }
      });
    } catch (error) {
      if (!mounted) return;
      showSnack(context, ApiService.errorMessage(error), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasUnread = _items.any((e) => e['is_read'] != true);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          if (hasUnread)
            TextButton(onPressed: _markAll, child: const Text('Tandai semua')),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? EmptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Gagal memuat notifikasi',
              message: _error,
              action: FilledButton(onPressed: _load, child: const Text('Coba Lagi')),
            )
          : _items.isEmpty
          ? const EmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'Belum ada notifikasi',
              message: 'Pembaruan transaksi, test drive, dan chat akan muncul di sini.',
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
                  final unread = item['is_read'] != true;

                  return HairlineCard(
                    borderColor: unread ? AppColors.hairlineGoldStrong : AppColors.hairline,
                    onTap: () => _markRead(item),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: AppColors.goldTint,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Icon(
                            _icon(item['notification_type']?.toString() ?? ''),
                            size: 20,
                            color: AppColors.gold,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item['title']?.toString() ?? '',
                                style: AppText.body(14, weight: unread ? FontWeight.w700 : FontWeight.w500),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item['message']?.toString() ?? '',
                                style: AppText.body(13, color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _date(item['created_at']),
                                style: AppText.body(11, color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                        if (unread)
                          Container(
                            margin: const EdgeInsets.only(top: 4, left: 8),
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: AppColors.gold,
                              shape: BoxShape.circle,
                            ),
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
