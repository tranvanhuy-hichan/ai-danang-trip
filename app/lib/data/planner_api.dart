import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../shared/models/itinerary.dart';
import '../shared/models/trip_request.dart';
import 'catalog_api.dart';
import 'trip_sync.dart';

class PlannerApi {
  PlannerApi(this._dio, this._catalog);
  final Dio _dio;
  final CatalogApi _catalog;

  Future<Map<String, dynamic>> parseRequest(String prompt) async {
    final r = await _dio.post<Map<String, dynamic>>('/trips/parse-request', data: {'prompt': prompt});
    return r.data ?? {};
  }

  Future<Itinerary> generate(String key, TripRequest request) async {
    await _catalog.list('/pois');
    final r = await _dio.post<Map<String, dynamic>>('/trips/$key/itineraries:generate', data: {
      'start_date': request.startDate.toIso8601String().substring(0, 10),
      'end_date': request.endDate.toIso8601String().substring(0, 10),
      'adults': request.adults,
      'children_ages': request.childrenAges,
      'budget_total': request.budgetTotal,
      'interests': request.interests.toList(),
      'stroller': request.stroller,
      'pace': request.pace.name,
    });
    final snap = r.data!['itinerary'] as Map<String, dynamic>;
    return tripFromSnapshot(snap);
  }

  Future<List<Map<String, dynamic>>> aiEdit(String key, String instruction, List<String> excludeSlugs) async {
    final r = await _dio.post<Map<String, dynamic>>('/itineraries/$key:ai-edit', data: {
      'instruction': instruction,
      'exclude_slugs': excludeSlugs,
    });
    return (r.data?['alternatives'] as List? ?? []).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> contextForecast(String key) async {
    final r = await _dio.get<Map<String, dynamic>>('/trips/$key/context');
    return (r.data?['forecast'] as List? ?? []).cast<Map<String, dynamic>>();
  }

  Future<List<List<double>>> routePoints(String key, int day) async {
    final r = await _dio.get<Map<String, dynamic>>('/trips/$key/map', queryParameters: {'day': day});
    final features = (r.data?['features'] as List? ?? []).cast<Map<String, dynamic>>();
    for (final f in features) {
      final geom = f['geometry'] as Map?;
      if (geom?['type'] == 'LineString') {
        final coords = (geom?['coordinates'] as List? ?? []);
        return [for (final c in coords) [(c[1] as num).toDouble(), (c[0] as num).toDouble()]];
      }
    }
    return const [];
  }
}

final plannerApiProvider = Provider((ref) => PlannerApi(ref.watch(dioProvider), ref.watch(catalogApiProvider)));
