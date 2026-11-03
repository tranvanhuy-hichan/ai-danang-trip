import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

/// Lớp nền bản đồ OpenStreetMap (cần mạng; thiếu mạng bản đồ chỉ hiện ô trống, không lỗi).
/// Lưu ý chính sách OSM: dùng cho demo/lượng nhỏ; sản phẩm thật nên dùng nhà cung cấp tile riêng (MapTiler/Goong...).
TileLayer osmTileLayer() => TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'vn.danangtrip.danangtrip_app',
    );

class MapAttribution extends StatelessWidget {
  const MapAttribution({super.key});

  @override
  Widget build(BuildContext context) => Positioned(
        right: 6,
        bottom: 4,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.8), borderRadius: BorderRadius.circular(4)),
          child: const Text('© OpenStreetMap contributors', style: TextStyle(fontSize: 9.5, color: Color(0xFF475569))),
        ),
      );
}
