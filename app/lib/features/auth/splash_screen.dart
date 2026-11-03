import 'package:flutter/material.dart';

import '../../shared/widgets/photo.dart';

/// Hiện trong lúc app khôi phục phiên đã lưu (chưa biết đã đăng nhập hay chưa).
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Stack(fit: StackFit.expand, children: [
          Photo('assets/images/hero.jpg', radius: 0, alignment: Alignment(-0.35, 0)),
          ColoredBox(color: Color(0x99000000)),
          Center(child: CircularProgressIndicator(color: Colors.white)),
        ]),
      );
}
