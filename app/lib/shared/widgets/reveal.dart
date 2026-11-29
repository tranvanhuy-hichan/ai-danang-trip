import 'package:flutter/material.dart';

/// Giữ API cũ nhưng không còn hiệu ứng: animation theo từng thẻ chạy lại mỗi khi cuộn (item dựng lại)
/// và chồng lên hiệu ứng chuyển trang nên gây giật. Chuyển trang đã có fade ở router.
class Reveal extends StatelessWidget {
  const Reveal({super.key, required this.child, this.index = 0, this.dy = 18});
  final Widget child;
  final int index;
  final double dy;

  @override
  Widget build(BuildContext context) => child;
}

/// Khung giữ chỗ khi đang tải.
class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.width, this.height = 16, this.radius = 8});
  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFFE8EFF6),
          borderRadius: BorderRadius.circular(radius),
        ),
      );
}
