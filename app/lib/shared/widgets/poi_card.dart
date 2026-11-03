import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../lang.dart';
import '../models/poi.dart';
import 'photo.dart';

class RatingText extends StatelessWidget {
  const RatingText(this.rating, {super.key});
  final double rating;

  @override
  Widget build(BuildContext context) => rating <= 0
      ? Text(context.t(const LText('New', 'Mới')), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: AppColors.teal))
      : Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.star_rounded, size: 16, color: AppColors.star),
        const SizedBox(width: 2),
        Text('$rating', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      ]);
}

/// Nhãn chữ nhỏ trên ảnh (Sponsored, Verified).
class PhotoTag extends StatelessWidget {
  const PhotoTag(this.label, {super.key, this.color = Colors.white, this.fg = AppColors.ink});
  final String label;
  final Color color;
  final Color fg;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
        child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
      );
}

Widget priceLevelText(int level) => Text.rich(TextSpan(children: [
      TextSpan(text: '₫' * level, style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700)),
      TextSpan(text: '₫' * (4 - level), style: const TextStyle(color: Color(0xFFC4CEDA), fontWeight: FontWeight.w700)),
    ]), style: const TextStyle(fontSize: 14, letterSpacing: 1));

void openPoi(BuildContext context, Poi poi, String heroTag) => context.push('/poi/${poi.id}', extra: heroTag);

/// Ảnh địa điểm (assets; thiếu ảnh -> ô xám trung tính).
Widget poiPhoto(Poi poi, {double radius = AppRadius.medium, double? aspectRatio, Widget? child}) =>
    Photo(poi.image, radius: radius, aspectRatio: aspectRatio, child: child);

/// Thẻ cho Home (cuộn ngang): ảnh 4:3, chữ nằm DƯỚI ảnh.
class PoiTile extends StatelessWidget {
  const PoiTile({super.key, required this.poi, this.width = 200, this.heroPrefix = 'home'});
  final Poi poi;
  final double width;
  final String heroPrefix;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tag = '$heroPrefix-${poi.id}';
    return GestureDetector(
      onTap: () => openPoi(context, poi, tag),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: width,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Hero(
            tag: tag,
            child: poiPhoto(poi, aspectRatio: 4 / 3, child: poi.sponsored ? Positioned(top: 8, left: 8, child: PhotoTag(l10n.sponsored)) : null),
          ),
          const SizedBox(height: 10),
          Text(poi.nameFor(context.lang), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5, height: 1.25)),
          const SizedBox(height: 3),
          Row(children: [
            Expanded(child: Text(poi.area, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 12.5))),
            RatingText(poi.rating),
          ]),
        ]),
      ),
    );
  }
}

/// Thẻ cho Explore (feed dọc): ảnh lớn 4:3, trái tim ở góc, thông tin bên dưới.
class PoiCard extends StatelessWidget {
  const PoiCard({super.key, required this.poi, this.saved = false, this.onSave, this.onAdd});
  final Poi poi;
  final bool saved;
  final VoidCallback? onSave;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tag = 'explore-${poi.id}';
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => openPoi(context, poi, tag),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Hero(
          tag: tag,
          child: poiPhoto(
            poi,
            aspectRatio: 4 / 3,
            child: Stack(children: [
              Positioned(
                top: 10,
                left: 10,
                child: Wrap(spacing: 6, children: [
                  if (poi.sponsored) PhotoTag(l10n.sponsored),
                  if (poi.verified) PhotoTag(l10n.verifiedLocal),
                ]),
              ),
              if (onSave != null)
                Positioned(
                  top: 2,
                  right: 2,
                  child: IconButton(
                    tooltip: l10n.saved,
                    onPressed: onSave,
                    icon: Icon(saved ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: 26, color: saved ? AppColors.danger : Colors.white, shadows: const [Shadow(color: Color(0x80000000), blurRadius: 6)]),
                  ),
                ),
              Positioned(
                bottom: 10,
                left: 10,
                child: Row(children: [
                  if (poi.familyScore >= 80) const PhotoTag('Family ★', color: Color(0xE6FFFFFF)),
                  if (poi.event != null) ...[const SizedBox(width: 6), PhotoTag(poi.event!.of(context.lang).split('·').first.trim(), color: AppColors.sun, fg: Colors.white)],
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(poi.nameFor(context.lang), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16.5, height: 1.25))),
          const SizedBox(width: 8),
          RatingText(poi.rating),
        ]),
        const SizedBox(height: 2),
        Text(poi.area, style: const TextStyle(color: AppColors.muted, fontSize: 13.5)),
        const SizedBox(height: 6),
        Text(context.t(poi.blurb), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 13.5, height: 1.4)),
        const SizedBox(height: 10),
        Row(children: [
          priceLevelText(poi.priceLevel),
          const SizedBox(width: 12),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: onAdd == null
                  ? const SizedBox.shrink()
                  : OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38), padding: const EdgeInsets.symmetric(horizontal: 14), side: const BorderSide(color: AppColors.accent), foregroundColor: AppColors.accent),
                      onPressed: onAdd,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(l10n.addToTrip, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5)),
                    ),
            ),
          ),
        ]),
      ]),
    );
  }
}
