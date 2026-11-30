import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';

class AdminApi {
  AdminApi(this._dio);
  final Dio _dio;

  Future<Map<String, dynamic>> stats() async =>
      (await _dio.get<Map<String, dynamic>>('/admin/stats')).data ?? {};

  Future<List<Map<String, dynamic>>> pois({String? status}) async =>
      ((await _dio.get<List<dynamic>>('/admin/pois', queryParameters: {if (status != null) 'status': status})).data ?? [])
          .cast<Map<String, dynamic>>();

  Future<void> approvePoi(String id) => _dio.post<void>('/admin/pois/$id:approve');
  Future<void> rejectPoi(String id, String reason) => _dio.post<void>('/admin/pois/$id:reject', data: {'reason': reason});
  Future<void> suspendPoi(String id, String reason) => _dio.post<void>('/admin/pois/$id:suspend', data: {'reason': reason});

  Future<List<Map<String, dynamic>>> verifications({String? status}) async =>
      ((await _dio.get<List<dynamic>>('/admin/verifications', queryParameters: {if (status != null) 'status': status})).data ?? [])
          .cast<Map<String, dynamic>>();

  Future<void> approveVerification(String id) => _dio.post<void>('/admin/verifications/$id:approve');
  Future<void> rejectVerification(String id, String reason) => _dio.post<void>('/admin/verifications/$id:reject', data: {'reason': reason});

  Future<List<Map<String, dynamic>>> reports() async =>
      ((await _dio.get<List<dynamic>>('/admin/reports')).data ?? []).cast<Map<String, dynamic>>();

  Future<void> resolveReport(String id, {required String action, bool suspendPoi = false}) =>
      _dio.post<void>('/admin/reports/$id:resolve', data: {'action': action, 'suspend_poi': suspendPoi});

  Future<List<Map<String, dynamic>>> users({String? role, String? q}) async =>
      ((await _dio.get<List<dynamic>>('/admin/users', queryParameters: {if (role != null) 'role': role, if (q != null && q.isNotEmpty) 'q': q})).data ?? [])
          .cast<Map<String, dynamic>>();

  Future<void> updateUser(String id, {String? status, String? role, String? adminRole}) =>
      _dio.patch<void>('/admin/users/$id', data: {
        if (status != null) 'status': status,
        if (role != null) 'role': role,
        if (adminRole != null) 'admin_role': adminRole,
      });

  Future<List<Map<String, dynamic>>> events() async =>
      ((await _dio.get<List<dynamic>>('/admin/events')).data ?? []).cast<Map<String, dynamic>>();

  Future<void> createEvent(Map<String, dynamic> body) => _dio.post<void>('/admin/events', data: body);
  Future<void> publishEvent(String id) => _dio.post<void>('/admin/events/$id:publish');
  Future<void> deleteEvent(String id) => _dio.delete<void>('/admin/events/$id');

  Future<List<Map<String, dynamic>>> tags() async =>
      ((await _dio.get<List<dynamic>>('/admin/tags')).data ?? []).cast<Map<String, dynamic>>();

  Future<void> createTag(Map<String, dynamic> body) => _dio.post<void>('/admin/tags', data: body);
  Future<void> deleteTag(String id) => _dio.delete<void>('/admin/tags/$id');

  Future<List<Map<String, dynamic>>> knowledge() async =>
      ((await _dio.get<List<dynamic>>('/admin/knowledge')).data ?? []).cast<Map<String, dynamic>>();

  Future<void> createKnowledge(Map<String, dynamic> body) => _dio.post<void>('/admin/knowledge', data: body);
  Future<void> deleteKnowledge(String id) => _dio.delete<void>('/admin/knowledge/$id');

  Future<List<Map<String, dynamic>>> articles() async =>
      ((await _dio.get<List<dynamic>>('/admin/articles')).data ?? []).cast<Map<String, dynamic>>();
  Future<void> createArticle(Map<String, dynamic> body) => _dio.post<void>('/admin/articles', data: body);
  Future<void> deleteArticle(String id) => _dio.delete<void>('/admin/articles/$id');

  Future<List<Map<String, dynamic>>> campaigns() async =>
      ((await _dio.get<List<dynamic>>('/admin/campaigns')).data ?? []).cast<Map<String, dynamic>>();

  Future<void> approveCampaign(String id) => _dio.post<void>('/admin/campaigns/$id:approve');
  Future<void> rejectCampaign(String id) => _dio.post<void>('/admin/campaigns/$id:reject');

  Future<List<Map<String, dynamic>>> agentLogs() async =>
      ((await _dio.get<List<dynamic>>('/admin/agent-logs')).data ?? []).cast<Map<String, dynamic>>();

  Future<List<Map<String, dynamic>>> auditLog() async =>
      ((await _dio.get<List<dynamic>>('/admin/audit-log')).data ?? []).cast<Map<String, dynamic>>();
}

final adminApiProvider = Provider((ref) => AdminApi(ref.watch(dioProvider)));
