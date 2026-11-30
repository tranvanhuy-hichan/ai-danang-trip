import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../shared/lang.dart';
import '../shared/models/poi.dart';
import 'pois.dart';

final liveCatalogProvider = Provider<bool>((ref) => true);
final catalogApiProvider = Provider((ref) => CatalogApi(ref.watch(dioProvider)));

const _legacyIds = {
  'cau-rong': 'dragon-bridge',
  'bai-bien-my-khe': 'my-khe',
  'chua-linh-ung-son-tra': 'linh-ung',
  'ngu-hanh-son': 'marble-mountains',
  'ba-na-hills': 'ba-na',
  'bao-tang-cham': 'cham-museum',
  'cho-han': 'han-market',
  'pho-co-hoi-an': 'hoi-an',
  'mi-quang-ba-mua': 'mi-quang',
  'han-river-walk': 'han-river',
};

const _areas = {
  'hai_chau': 'Hải Châu',
  'my_khe': 'Mỹ Khê',
  'son_tra': 'Sơn Trà',
  'ngu_hanh_son': 'Ngũ Hành Sơn',
  'ba_na': 'Bà Nà',
  'hoi_an': 'Hội An',
  'hai_van': 'Hải Vân',
};

class CatalogApi {
  CatalogApi(this._dio);
  final Dio _dio;

  static String slug(String id) => _legacyIds.entries.where((e) => e.value == id).firstOrNull?.key ?? id;

  Future<List<Poi>> list(String path, {Map<String, dynamic>? query}) async {
    final response = await _dio.get<List<dynamic>>(path, queryParameters: query);
    return response.data!.map((row) => _decode(Map<String, dynamic>.from(row as Map))).toList();
  }

  Future<Poi> detail(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/pois/${Uri.encodeComponent(slug(id))}');
    return _decode(response.data!);
  }

  Future<void> setSaved(String id, bool saved) async {
    final path = '/saved/${Uri.encodeComponent(slug(id))}';
    if (saved) {
      await _dio.put<void>(path);
    } else {
      await _dio.delete<void>(path);
    }
  }

  Poi _decode(Map<String, dynamic> row) {
    final slug = row['slug'] as String;
    final id = _legacyIds[slug] ?? slug;
    final demo = allPois.where((p) => p.id == id).firstOrNull;
    final vi = row['name'] as String;
    final en = row['name_en'] as String? ?? vi;
    final viDescription = row['description'] as String? ?? '';
    final viStory = row['story'] as String?;
    final area = row['area_code'] as String?;
    final priceRows = (row['prices'] as List).cast<Map>();
    final prices = priceRows.map((p) => (p['amount'] as num).round()).toList();
    final ticket = priceRows.where((p) => p['kind'] == 'ticket' && p['amount'] > 0).firstOrNull;
    final schedule = (row['schedule'] as List)
        .cast<Map>()
        .where((h) => h['closed'] == false && h['open'] != null && h['close'] != null)
        .map((h) => (h['weekday'] as int, (h['open'] as String).substring(0, 5), (h['close'] as String).substring(0, 5)))
        .toList();
    final first = schedule.firstOrNull;
    final hours = first == null
        ? ''
        : first.$2 == '00:00' && first.$3 == '23:59' ? '24h' : '${first.$2}–${first.$3}';
    final poi = Poi(
      id: id, name: en, nameVi: vi, type: row['type'] as String,
      area: _areas[area] ?? area ?? '',
      blurb: LText(row['description_en'] as String? ?? viDescription, viDescription),
      story: viStory == null ? null : LText(row['story_en'] as String? ?? viStory, viStory),
      lat: (row['lat'] as num).toDouble(), lng: (row['lng'] as num).toDouble(),
      rating: (row['rating_avg'] as num?)?.toDouble() ?? 0,
      priceLevel: row['price_level'] as int? ?? 1,
      familyScore: row['family_score'] as int? ?? 0,
      accessScore: row['accessibility_score'] as int? ?? 0,
      durationMin: row['avg_duration_min'] as int? ?? 60,
      isOutdoor: row['is_outdoor'] as bool? ?? false,
      tags: Set<String>.from(row['tags'] as List),
      amenities: List<String>.from(row['amenities'] as List),
      hours: hours,
      weeklyHours: {for (final h in schedule) h.$1: (h.$2, h.$3)},
      costPerPerson: prices.isEmpty ? (0, 0) : (prices.first, prices.last),
      ticket: row['bookable'] == true && ticket != null && demo?.ticket != null
          ? TicketInfo(adult: (ticket['amount'] as num).round(), child: (ticket['child_amount'] as num?)?.round() ?? 0,
              slots: demo!.ticket!.slots, capacity: demo.ticket!.capacity)
          : null,
      voucher: demo?.voucher,
      photo: (row['photos'] as List?)?.cast<String>().firstOrNull,
    );
    registerCatalogPoi(poi);
    return poi;
  }

  Future<void> recordFeedEvent(String poiId, String type, {Map<String, dynamic> ctx = const {}}) async {
    try {
      await _dio.post<void>('/feed/events', data: {'poi_id': poiId, 'type': type, 'ctx': ctx});
    } catch (_) {}
  }

  Future<void> reportPoi(String slug, String reason) async {
    await _dio.post<void>('/pois/$slug/reports', data: {'reason': reason});
  }

  Future<List<Map<String, dynamic>>> poiEvents(String slug, {String lang = 'vi'}) async {
    final r = await _dio.get<List<dynamic>>('/pois/$slug/events', queryParameters: {'lang': lang});
    return (r.data ?? []).cast<Map<String, dynamic>>();
  }
}

final poiEventsProvider = FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>(
  (ref, slug) => ref.watch(liveCatalogProvider) ? ref.watch(catalogApiProvider).poiEvents(slug) : Future.value(const []),
);

final catalogArticlesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  if (!ref.watch(liveCatalogProvider)) return const [];
  final r = await ref.watch(dioProvider).get<List<dynamic>>('/articles');
  return (r.data ?? []).cast<Map<String, dynamic>>();
});

final catalogDetailProvider = FutureProvider.autoDispose.family<Poi, String>(
  (ref, id) => ref.watch(catalogApiProvider).detail(id),
);

final catalogEventsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  if (!ref.watch(liveCatalogProvider)) return const [];
  final local = DateTime.now().toUtc().add(const Duration(hours: 7));
  String day(DateTime date) => date.toIso8601String().substring(0, 10);
  final response = await ref.watch(dioProvider).get<List<dynamic>>(
    '/events',
    queryParameters: {'start': day(local), 'end': day(local.add(const Duration(days: 7)))},
  );
  return response.data!.cast<Map<String, dynamic>>();
});
