import 'package:flutter/material.dart';

import '../model/kendaraan_model.dart';
import '../theme/app_theme.dart';

void showSnack(BuildContext context, String message, {bool error = false}) {
  if (!context.mounted) return;

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: AppText.body(
            14,
            color: error ? AppColors.error : AppColors.textPrimary,
          ),
        ),
      ),
    );
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Ya',
  bool danger = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surfaceElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.dialog),
        side: BorderSide(color: AppColors.hairlineGoldStrong),
      ),
      title: Text(title, style: AppText.display(20, weight: FontWeight.w600)),
      content: Text(message, style: AppText.body(14, color: AppColors.textSecondary)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: danger
              ? FilledButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: AppColors.canvas,
                )
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );

  return result == true;
}

// Kartu dengan hairline border (Level 1: surface #0E131B)
class HairlineCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;

  const HairlineCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.color,
    this.borderColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
        side: BorderSide(color: borderColor ?? AppColors.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  final String text;

  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(text.toUpperCase(), style: AppText.label());
  }
}

// Lencana mikro (radius 2-4px)
class MicroBadge extends StatelessWidget {
  final String text;
  final Color? color;
  final IconData? icon;

  const MicroBadge(
    this.text, {
    super.key,
    this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final tone = color ?? AppColors.gold;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.canvas.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(AppRadii.tight),
        border: Border.all(color: tone.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: tone),
            const SizedBox(width: 4),
          ],
          Text(text.toUpperCase(), style: AppText.label(color: tone)),
        ],
      ),
    );
  }
}

Color statusColor(String status) {
  switch (status) {
    case 'available':
      return AppColors.success;
    case 'reserved':
      return AppColors.goldLight;
    case 'sold':
      return AppColors.error;
    default:
      return AppColors.textMuted;
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: AppColors.goldDark),
            const SizedBox(height: AppSpacing.lg),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppText.display(20, weight: FontWeight.w600),
            ),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: AppText.body(14, color: AppColors.textMuted),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

// Gambar jaringan dengan fallback
class NetImage extends StatelessWidget {
  final String url;
  final BoxFit fit;
  final String? semanticLabel;

  const NetImage(
    this.url, {
    super.key,
    this.fit = BoxFit.cover,
    this.semanticLabel,
  });

  Widget _placeholder() {
    return Container(
      color: AppColors.surfaceElevated,
      alignment: Alignment.center,
      child: Semantics(
        image: true,
        label: semanticLabel ?? 'Gambar tidak tersedia',
        child: Icon(
          Icons.directions_car_filled_outlined,
          color: AppColors.goldDark,
          size: 36,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) return _placeholder();

    return Image.network(
      url,
      fit: fit,
      cacheWidth: 1280,
      gaplessPlayback: true,
      semanticLabel: semanticLabel,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          color: AppColors.surfaceElevated,
          alignment: Alignment.center,
          child: Semantics(
            label: 'Memuat gambar',
            liveRegion: true,
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                value: progress.expectedTotalBytes == null
                    ? null
                    : progress.cumulativeBytesLoaded /
                          progress.expectedTotalBytes!,
              ),
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) => _placeholder(),
    );
  }
}

// Kartu inventori kendaraan (DESIGN.md: Vehicle Inventory Cards)
class VehicleCard extends StatefulWidget {
  final Kendaraan kendaraan;
  final bool favorit;
  final VoidCallback onTap;
  final VoidCallback onFavorite;
  final Widget? staffMenu;

  const VehicleCard({
    super.key,
    required this.kendaraan,
    required this.favorit,
    required this.onTap,
    required this.onFavorite,
    this.staffMenu,
  });

  @override
  State<VehicleCard> createState() => _VehicleCardState();
}

class _VehicleCardState extends State<VehicleCard> {
  bool _hover = false;

  Widget _spec(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: AppText.label()),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body(13, weight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final k = widget.kendaraan;

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.control),
          border: Border.all(
            // Specular edge: garis tepi menyala emas saat hover
            color: _hover
                ? AppColors.gold.withValues(alpha: 0.6)
                : AppColors.hairline,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 16 / 10,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    NetImage(k.gambar, semanticLabel: 'Gambar ${k.nama}'),
                    Positioned(
                      left: 10,
                      bottom: 10,
                      child: MicroBadge(
                        k.tersedia ? k.kondisiLabel : k.statusLabel,
                        color: k.tersedia
                            ? AppColors.gold
                            : statusColor(k.status),
                        icon: k.tersedia
                            ? Icons.verified_outlined
                            : Icons.lock_outline_rounded,
                      ),
                    ),
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Row(
                        children: [
                          if (widget.staffMenu != null) widget.staffMenu!,
                          IconButton(
                            tooltip: widget.favorit
                                ? 'Hapus dari favorit'
                                : 'Tambah ke favorit',
                            onPressed: widget.onFavorite,
                            visualDensity: VisualDensity.compact,
                            style: IconButton.styleFrom(
                              backgroundColor:
                                  AppColors.canvas.withValues(alpha: 0.6),
                            ),
                            icon: Icon(
                              widget.favorit
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 18,
                              color: widget.favorit
                                  ? AppColors.gold
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      k.nama,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.display(18, weight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _spec('Tahun', k.tahun),
                        _spec('Jarak', k.kilometer),
                        _spec('Trans.', k.transmisi),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 12),
                    Text(k.hargaFormat, style: AppText.price(size: 20)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
