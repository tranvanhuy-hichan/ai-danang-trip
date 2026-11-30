import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../core/api/api_client.dart';

class CommerceApi {
  CommerceApi(this._dio);
  final Dio _dio;

  Future<Map<String, double>> fxRates() async {
    final r = await _dio.get<Map<String, dynamic>>('/fx-rates');
    final raw = (r.data?['rates'] as Map? ?? {});
    return raw.map((k, v) => MapEntry('$k', (v as num).toDouble()));
  }

  Future<Map<String, dynamic>> scanReceipt(String tripKey, XFile file) async {
    final form = FormData.fromMap({
      'file': MultipartFile.fromBytes(await file.readAsBytes(), filename: file.name),
    });
    final r = await _dio.post<Map<String, dynamic>>('/trips/$tripKey/expenses:scan', data: form);
    return (r.data?['draft'] as Map<String, dynamic>?) ?? {};
  }

  Future<Map<String, dynamic>> availability(String slug, DateTime date) async {
    final r = await _dio.get<Map<String, dynamic>>('/pois/$slug/availability', queryParameters: {'date': date.toIso8601String().substring(0, 10)});
    return r.data ?? {};
  }

  Future<Map<String, dynamic>> createAndPayBooking({
    required String poiId,
    required DateTime date,
    required String slot,
    required int adults,
    required int children,
  }) async {
    final created = await _dio.post<Map<String, dynamic>>('/bookings', data: {
      'poi_id': poiId,
      'date': date.toIso8601String().substring(0, 10),
      'slot': slot,
      'adults': adults,
      'children': children,
    });
    final bid = created.data!['id'] as String;
    final paid = await _dio.post<Map<String, dynamic>>('/bookings/$bid:pay', data: {'provider': 'sandbox'});
    return paid.data ?? {};
  }

  Future<List<Map<String, dynamic>>> listBookings() async =>
      ((await _dio.get<List<dynamic>>('/bookings')).data ?? []).cast<Map<String, dynamic>>();

  Future<List<Map<String, dynamic>>> poiVouchers(String slug) async =>
      ((await _dio.get<List<dynamic>>('/pois/$slug/vouchers')).data ?? []).cast<Map<String, dynamic>>();

  Future<Map<String, dynamic>> claimVoucher(String voucherId) async =>
      (await _dio.post<Map<String, dynamic>>('/vouchers/$voucherId:claim')).data ?? {};

  Future<List<Map<String, dynamic>>> myVouchers() async =>
      ((await _dio.get<List<dynamic>>('/me/vouchers')).data ?? []).cast<Map<String, dynamic>>();
}

final commerceApiProvider = Provider((ref) => CommerceApi(ref.watch(dioProvider)));
