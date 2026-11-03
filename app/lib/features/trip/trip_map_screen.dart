import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';
import '../../data/pois.dart';
import '../../data/repositories.dart';
import '../../data/trip_engine.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/lang.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/map_tiles.dart';
import '../../shared/widgets/photo.dart';

/// Bản đồ lịch trình (F04): điểm đánh số theo thứ tự, đường nối, thẻ điểm dừng cuộn ngang đồng bộ với bản đồ.
class TripMapScreen extends ConsumerStatefulWidget {
  const TripMapScreen({super.key, required this.tripId, this.initialDay = 0});
  final String tripId;
  final int initialDay;

  @override
  ConsumerState<TripMapScreen> createState() => _TripMapScreenState();
}

class _TripMapScreenState extends ConsumerState<TripMapScreen> {
  final _map = MapController();
  late final _pager = PageController(viewportFraction: 0.86);
  late int _day = widget.initialDay;
  int _selected = 0;

  @override
  void dispose() {
    _pager.dispose();
    _map.dispose();
    super.dispose();
  }

  List<LatLng> _points(int day) {
    final trip = ref.read(tripProvider(widget.tripId))!;
    return [for (final i in trip.days[day].items) LatLng(poiById(i.poiId).lat, poiById(i.poiId).lng)];
  }

  void _fit() {
    final pts = _points(_day);
    if (pts.isEmpty) return;
    _map.fitCamera(CameraFit.bounds(bounds: LatLngBounds.fromPoints(pts), padding: const EdgeInsets.fromLTRB(50, 120, 50, 230), maxZoom: 15));
  }

  Future<void> _navigate(double lat, double lng) async {
    final uri = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).errorGeneric)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final trip = ref.watch(tripProvider(widget.tripId));
    if (trip == null) return Scaffold(appBar: AppBar());
    final day = trip.days[_day.clamp(0, trip.days.length - 1)];
    final pts = [for (final i in day.items) LatLng(poiById(i.poiId).lat, poiById(i.poiId).lng)];
    final l10n = AppLocalizations.of(context);
    final km = [for (var i = 1; i < day.items.length; i++) distanceKm(poiById(day.items[i - 1].poiId), poiById(day.items[i].poiId))].fold(0.0, (a, b) => a + b);

    return Scaffold(
      body: Stack(children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: pts.isEmpty ? const LatLng(16.0544, 108.2022) : pts.first,
            initialZoom: 12,
            initialCameraFit: pts.length > 1 ? CameraFit.bounds(bounds: LatLngBounds.fromPoints(pts), padding: const EdgeInsets.fromLTRB(50, 120, 50, 230), maxZoom: 15) : null,
          ),
          children: [
            osmTileLayer(),
            PolylineLayer(polylines: [Polyline(points: pts, strokeWidth: 4, color: AppColors.accent.withValues(alpha: 0.85), borderStrokeWidth: 1.5, borderColor: Colors.white)]),
            MarkerLayer(markers: [
              for (var i = 0; i < pts.length; i++)
                Marker(
                  point: pts[i],
                  width: 44,
                  height: 44,
                  child: GestureDetector(
                    onTap: () => _pager.animateToPage(i, duration: const Duration(milliseconds: 300), curve: Curves.easeOut),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: EdgeInsets.all(i == _selected ? 2 : 8),
                      decoration: BoxDecoration(
                        color: i == _selected ? AppColors.accent : Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.accent, width: 2.5),
                        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)],
                      ),
                      alignment: Alignment.center,
                      child: Text('${i + 1}', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: i == _selected ? Colors.white : AppColors.accent)),
                    ),
                  ),
                ),
            ]),
            const MapAttribution(),
          ],
        ),
        // Thanh trên: quay lại + chọn ngày
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Row(children: [
              PhotoIconButton(icon: Icons.arrow_back_rounded, onPressed: () => context.pop()),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: trip.days.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final on = i == _day;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _day = i;
                            _selected = 0;
                          });
                          if (_pager.hasClients) _pager.jumpToPage(0);
                          WidgetsBinding.instance.addPostFrameCallback((_) => _fit());
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: on ? AppColors.accent : Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)]),
                          child: Text(l10n.dayN(i + 1), style: TextStyle(fontWeight: FontWeight.w700, color: on ? Colors.white : AppColors.ink)),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ]),
          ),
        ),
        // Thẻ các điểm dừng
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: SafeArea(
            top: false,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)]),
                child: Text('${day.items.length} ${context.t(const LText('stops', 'điểm dừng'))} · ~${km.toStringAsFixed(1)} km', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              ),
              SizedBox(
                height: 128,
                child: PageView.builder(
                  controller: _pager,
                  itemCount: day.items.length,
                  onPageChanged: (i) {
                    setState(() => _selected = i);
                    _map.move(pts[i], 14.5);
                  },
                  itemBuilder: (_, i) {
                    final it = day.items[i];
                    final p = poiById(it.poiId);
                    return Container(
                      margin: const EdgeInsets.fromLTRB(6, 0, 6, 12),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(AppRadius.medium + 2), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10)]),
                      child: Row(children: [
                        SizedBox(width: 84, height: 84, child: Photo(p.image)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                            Text('${i + 1}. ${p.nameFor(context.lang)}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, height: 1.2)),
                            const SizedBox(height: 2),
                            Text('${fmtTime(it.startMin)}${it.travelMinutes != null ? ' · ${it.travelMinutes} min' : ''}', style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
                            const SizedBox(height: 6),
                            SizedBox(
                              height: 32,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 32), padding: const EdgeInsets.symmetric(horizontal: 10), side: const BorderSide(color: AppColors.accent), foregroundColor: AppColors.accent),
                                onPressed: () => _navigate(p.lat, p.lng),
                                icon: const Icon(Icons.navigation_rounded, size: 15),
                                label: Text(context.t(const LText('Navigate', 'Dẫn đường')), style: const TextStyle(fontSize: 12.5)),
                              ),
                            ),
                          ]),
                        ),
                      ]),
                    );
                  },
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
