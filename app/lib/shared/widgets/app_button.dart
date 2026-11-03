import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Nút chính: màu đặc, góc 8, không bóng.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, required this.onPressed, this.icon, this.loading = false, this.small = false});

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return SizedBox(
      height: small ? 40 : 50,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          disabledBackgroundColor: AppColors.accent.withValues(alpha: loading ? 1 : 0.4),
          minimumSize: Size(small ? 0 : double.infinity, small ? 40 : 50),
          padding: EdgeInsets.symmetric(horizontal: small ? 16 : 24),
        ),
        onPressed: enabled ? onPressed : null,
        child: loading
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
            : Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
                Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
              ]),
      ),
    );
  }
}

/// Nút icon tròn đặt trên ảnh (nền đen mờ, icon trắng).
class PhotoIconButton extends StatelessWidget {
  const PhotoIconButton({super.key, required this.icon, required this.onPressed, this.tooltip});
  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip ?? '',
        child: Material(
          color: Colors.black.withValues(alpha: 0.35),
          shape: const CircleBorder(),
          child: InkWell(customBorder: const CircleBorder(), onTap: onPressed, child: SizedBox(width: 40, height: 40, child: Icon(icon, color: Colors.white, size: 21))),
        ),
      );
}
