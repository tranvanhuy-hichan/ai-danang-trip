import 'package:danangtrip_app/data/catalog_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const base = String.fromEnvironment('LIVE_API');
  test('live catalog maps Supabase data into Flutter places', () async {
    final dio = Dio(BaseOptions(baseUrl: base));
    addTearDown(dio.close);
    final catalog = CatalogApi(dio);

    final feed = await catalog.list('/pois');
    expect(feed.length, greaterThanOrEqualTo(25));
    expect(feed.any((place) => place.id == 'demo-hai-chau-family-cafe'), isTrue);
    final results = await catalog.list('/pois/search', query: {'q': 'cau rong'});
    expect(results.first.id, 'dragon-bridge');
    final details = await catalog.detail('dragon-bridge');
    expect(details.nameVi, 'Cầu Rồng');
    expect(details.weeklyHours?[0], ('00:00', '23:59'));
  }, skip: base.isEmpty ? 'đặt LIVE_API để chạy' : false);
}
