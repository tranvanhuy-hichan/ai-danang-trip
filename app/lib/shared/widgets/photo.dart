import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Ảnh từ assets, cắt vừa khung. Thiếu ảnh -> ô xám trung tính (không vẽ giả).
/// Khi có ảnh thật từ server (`poi_media`) chỉ cần đổi sang Image.network ở đây.
class Photo extends StatelessWidget {
  const Photo(this.asset, {super.key, this.radius = AppRadius.medium, this.aspectRatio, this.alignment = Alignment.center, this.thumbnailWidth, this.child});
  final String? asset;
  final double radius;
  final double? aspectRatio;
  final Alignment alignment; // vị trí giữ lại khi ảnh bị cắt (BoxFit.cover)
  final double? thumbnailWidth;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final width = thumbnailWidth;
    // Luôn giới hạn kích thước giải mã: ảnh gốc ~1000px, giải mã đủ cỡ cho mỗi thẻ làm khựng khi cuộn.
    final cacheWidth = width == null ? 720 : (width * MediaQuery.devicePixelRatioOf(context)).round().clamp(1, 512);
    Widget img = Stack(fit: StackFit.expand, children: [
      if (asset == null)
        const ColoredBox(color: AppColors.surface)
      else
        Image.asset(asset!, cacheWidth: cacheWidth, fit: BoxFit.cover, alignment: alignment, errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.surface)),
      ?child,
    ]);
    if (aspectRatio != null) img = AspectRatio(aspectRatio: aspectRatio!, child: img);
    if (radius == 0) return img;
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: img);
  }
}

/// Lớp phủ tối dần để chữ trắng đọc được trên ảnh.
const photoScrimTop = BoxDecoration(
  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x8C0A2540), Color(0x000A2540)], stops: [0, 0.55]),
);
const photoScrimBottom = BoxDecoration(
  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x000A2540), Color(0xB30A2540)], stops: [0.3, 1]),
);
