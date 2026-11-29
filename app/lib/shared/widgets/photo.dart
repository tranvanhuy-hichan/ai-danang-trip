import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Cloud name Cloudinary (công khai, không phải secret). Ảnh nằm trong thư mục `aitrip/`. Đặt rỗng để chỉ dùng assets.
const cloudinaryCloudName = String.fromEnvironment('CLOUDINARY_CLOUD_NAME', defaultValue: 'r5egtdiu');

/// Test tắt cờ này để không gọi mạng thật.
bool cloudinaryEnabled = true;
String get cloudinaryCloud => cloudinaryEnabled ? cloudinaryCloudName : '';

/// `assets/images/ba-na.jpg` -> URL Cloudinary đã co kích thước; null nếu không phải ảnh của app.
String? cloudinaryUrl(String asset, int width) {
  if (cloudinaryCloud.isNotEmpty && asset.startsWith('http') && asset.contains('/image/upload/')) {
    return asset.replaceFirst('/image/upload/', '/image/upload/f_auto,q_auto,w_$width/'); // ảnh do đối tác tải lên
  }
  if (cloudinaryCloud.isEmpty || !asset.startsWith('assets/images/') || !asset.endsWith('.jpg')) return null;
  final name = asset.substring('assets/images/'.length, asset.length - 4);
  return 'https://res.cloudinary.com/$cloudinaryCloud/image/upload/f_auto,q_auto,w_$width/aitrip/$name';
}

/// Ảnh từ Cloudinary (dự phòng assets), cắt vừa khung. Thiếu ảnh -> ô xám trung tính (không vẽ giả).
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
        _image(asset!, cacheWidth),
      ?child,
    ]);
    if (aspectRatio != null) img = AspectRatio(aspectRatio: aspectRatio!, child: img);
    if (radius == 0) return img;
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: img);
  }
}

extension on Photo {
  Widget _image(String asset, int cacheWidth) {
    Widget local() => Image.asset(asset, cacheWidth: cacheWidth, fit: BoxFit.cover, alignment: alignment, errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.surface));
    final url = cloudinaryUrl(asset, cacheWidth);
    if (asset.startsWith('http') && url == null && cloudinaryCloud.isNotEmpty) return Image.network(asset, fit: BoxFit.cover, alignment: alignment, errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.surface));
    if (url == null) return local();
    return Image.network(url, fit: BoxFit.cover, alignment: alignment, gaplessPlayback: true, errorBuilder: (_, _, _) => local());
  }
}

/// Lớp phủ tối dần để chữ trắng đọc được trên ảnh.
const photoScrimTop = BoxDecoration(
  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x8C0A2540), Color(0x000A2540)], stops: [0, 0.55]),
);
const photoScrimBottom = BoxDecoration(
  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x000A2540), Color(0xB30A2540)], stops: [0.3, 1]),
);
