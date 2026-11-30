import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../core/api/api_client.dart';
import '../core/auth/auth_controller.dart';

enum PlaceStatus { draft, pending, approved, rejected }

PlaceStatus _status(String? s) => switch (s) {
      'approved' => PlaceStatus.approved,
      'rejected' || 'suspended' => PlaceStatus.rejected,
      'draft' => PlaceStatus.draft,
      _ => PlaceStatus.pending, // pending_review
    };

/// Địa điểm do đối tác (merchant) hoặc quản trị (admin) quản lý. Luồng: gửi duyệt → admin duyệt → hiển thị cho du khách.
class MerchantPlace {
  const MerchantPlace({
    this.id,
    this.slug,
    required this.name,
    required this.type,
    required this.address,
    required this.description,
    this.photos = const [],
    this.open = '08:00',
    this.close = '22:00',
    this.priceLevel = 2,
    this.amenities = const {},
    this.status = PlaceStatus.pending,
    this.statusNow = 'open',
    this.lat,
    this.lng,
    this.rejectReason,
    this.views = 0,
    this.saves = 0,
    this.adds = 0,
  });

  final String? id; // null khi chưa lưu
  final String? slug;
  final String name;
  final String type; // restaurant | cafe | attraction | craft_village | ...
  final String address;
  final String description;
  final List<String> photos; // URL Cloudinary; ảnh đầu là ảnh bìa
  final String open;
  final String close;
  final int priceLevel;
  final Set<String> amenities;
  final PlaceStatus status;
  final String statusNow; // open | closed_today | sold_out
  final double? lat;
  final double? lng;
  final String? rejectReason;
  final int views;
  final int saves;
  final int adds;

  String? get photo => photos.firstOrNull;

  factory MerchantPlace.fromJson(Map<String, dynamic> j) => MerchantPlace(
        id: j['id'] as String,
        slug: j['slug'] as String,
        name: j['name'] as String? ?? '',
        type: j['type'] as String,
        address: j['address'] as String? ?? '',
        description: j['description'] as String? ?? '',
        photos: (j['photos'] as List? ?? const []).cast<String>(),
        open: j['open'] as String? ?? '08:00',
        close: j['close'] as String? ?? '22:00',
        priceLevel: j['price_level'] as int? ?? 2,
        amenities: Set<String>.from(j['amenities'] as List? ?? const []),
        status: _status(j['status'] as String?),
        statusNow: j['status_now'] as String? ?? 'open',
        lat: (j['lat'] as num?)?.toDouble(),
        lng: (j['lng'] as num?)?.toDouble(),
        rejectReason: j['reject_reason'] as String?,
        views: j['views'] as int? ?? 0,
        saves: j['saves'] as int? ?? 0,
        adds: j['adds'] as int? ?? 0,
      );

  Map<String, dynamic> toJson({bool submit = true}) => {
        'name': name,
        'type': type,
        'address': address,
        'description': description,
        'price_level': priceLevel,
        'open': open,
        'close': close,
        'amenities': amenities.toList(),
        'photos': photos,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        'submit': submit,
      };
}

class PlacesApi {
  PlacesApi(this._dio);
  final Dio _dio;

  Future<List<MerchantPlace>> mine() async {
    final r = await _dio.get<List<dynamic>>('/places/mine');
    return r.data!.map((e) => MerchantPlace.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<MerchantPlace> save(MerchantPlace p, {bool submit = true}) async {
    final r = p.id == null
        ? await _dio.post<Map<String, dynamic>>('/places', data: p.toJson(submit: submit))
        : await _dio.put<Map<String, dynamic>>('/places/${p.id}', data: p.toJson(submit: submit));
    return MerchantPlace.fromJson(r.data!);
  }

  Future<MerchantPlace> submitDraft(String id) async {
    final r = await _dio.post<Map<String, dynamic>>('/places/$id:submit');
    return MerchantPlace.fromJson(r.data!);
  }

  Future<MerchantPlace> setStatusNow(String id, String statusNow) async {
    final r = await _dio.patch<Map<String, dynamic>>('/places/$id/status-now', data: {'status_now': statusNow});
    return MerchantPlace.fromJson(r.data!);
  }

  Future<void> delete(String id) => _dio.delete<void>('/places/$id');

  Future<MerchantPlace> review(String id, {required bool approve, String? reason}) async {
    final r = await _dio.post<Map<String, dynamic>>('/places/$id/review', data: {'approve': approve, 'reason': reason});
    return MerchantPlace.fromJson(r.data!);
  }

  /// Xin chữ ký từ backend rồi tải ảnh thẳng lên Cloudinary (secret không nằm trong app). Trả về URL ảnh.
  Future<String> uploadPhoto(XFile file) async {
    final sig = (await _dio.post<Map<String, dynamic>>('/uploads/sign')).data!;
    final form = FormData.fromMap({
      'file': MultipartFile.fromBytes(await file.readAsBytes(), filename: file.name),
      'api_key': sig['api_key'],
      'timestamp': sig['timestamp'],
      'folder': sig['folder'],
      'signature': sig['signature'],
    });
    final r = await Dio().post<Map<String, dynamic>>('https://api.cloudinary.com/v1_1/${sig['cloud_name']}/image/upload', data: form);
    return r.data!['secure_url'] as String;
  }
}

final placesApiProvider = Provider((ref) => PlacesApi(ref.watch(dioProvider)));

class MerchantPlacesController extends Notifier<List<MerchantPlace>> {
  @override
  List<MerchantPlace> build() {
    // Đăng nhập / đổi tài khoản -> tải lại danh sách của chính tài khoản đó.
    final partner = ref.watch(authProvider.select((a) => a.isMerchant));
    if (partner) Future.microtask(refresh);
    return const [];
  }

  Future<void> refresh() async {
    try {
      final rows = await ref.read(placesApiProvider).mine();
      if (ref.mounted) state = rows;
    } catch (_) {
      // Giữ danh sách hiện có; người dùng kéo tải lại sau.
    }
  }

  Future<void> save(MerchantPlace p, {bool submit = true}) async {
    final saved = await ref.read(placesApiProvider).save(p, submit: submit);
    state = [saved, ...state.where((x) => x.id != saved.id)];
  }

  Future<void> submitDraft(String id) async {
    final updated = await ref.read(placesApiProvider).submitDraft(id);
    state = [for (final p in state) p.id == id ? updated : p];
  }

  Future<void> setStatusNow(String id, String statusNow) async {
    final updated = await ref.read(placesApiProvider).setStatusNow(id, statusNow);
    state = [for (final p in state) p.id == id ? updated : p];
  }

  Future<void> remove(String id) async {
    await ref.read(placesApiProvider).delete(id);
    state = state.where((p) => p.id != id).toList();
  }

  /// Admin duyệt / từ chối.
  Future<void> review(String id, {required bool approve, String? reason}) async {
    final updated = await ref.read(placesApiProvider).review(id, approve: approve, reason: reason);
    state = [for (final p in state) p.id == id ? updated : p];
  }
}

final merchantPlacesProvider = NotifierProvider<MerchantPlacesController, List<MerchantPlace>>(MerchantPlacesController.new);

class MerchantApi {
  MerchantApi(this._dio);
  final Dio _dio;

  Future<Map<String, dynamic>> overview() async => (await _dio.get<Map<String, dynamic>>('/merchant/overview')).data ?? {};
  Future<List<Map<String, dynamic>>> insights() async =>
      ((await _dio.get<Map<String, dynamic>>('/merchant/insights')).data?['insights'] as List? ?? []).cast<Map<String, dynamic>>();

  Future<Map<String, dynamic>> getVerification() async => (await _dio.get<Map<String, dynamic>>('/merchant/verification')).data ?? {};
  Future<void> submitVerification({required String businessName, String? taxCode, String? phone, required List<Map<String, String>> documents}) =>
      _dio.post<void>('/merchant/verification', data: {
        'business_name': businessName,
        if (taxCode != null && taxCode.isNotEmpty) 'tax_code': taxCode,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        'documents': documents,
      });

  Future<List<Map<String, dynamic>>> vouchers() async => ((await _dio.get<List<dynamic>>('/merchant/vouchers')).data ?? []).cast<Map<String, dynamic>>();
  Future<void> createVoucher(Map<String, dynamic> body) => _dio.post<void>('/merchant/vouchers', data: body);
  Future<void> deleteVoucher(String id) => _dio.delete<void>('/merchant/vouchers/$id');
  Future<Map<String, dynamic>> redeemVoucher(String qrToken) async =>
      (await _dio.post<Map<String, dynamic>>('/merchant/vouchers:redeem', data: {'qr_token': qrToken})).data ?? {};

  Future<List<Map<String, dynamic>>> ticketTypes() async => ((await _dio.get<List<dynamic>>('/merchant/ticket-types')).data ?? []).cast<Map<String, dynamic>>();
  Future<void> createTicketType(Map<String, dynamic> body) => _dio.post<void>('/merchant/ticket-types', data: body);
  Future<Map<String, dynamic>> checkinBooking(String qrToken) async =>
      (await _dio.post<Map<String, dynamic>>('/merchant/bookings:check-in', data: {'qr_token': qrToken})).data ?? {};

  Future<List<Map<String, dynamic>>> campaigns() async => ((await _dio.get<List<dynamic>>('/merchant/campaigns')).data ?? []).cast<Map<String, dynamic>>();
  Future<void> createCampaign(Map<String, dynamic> body) => _dio.post<void>('/merchant/campaigns', data: body);

  Future<List<Map<String, dynamic>>> events() async => ((await _dio.get<List<dynamic>>('/merchant/events')).data ?? []).cast<Map<String, dynamic>>();
  Future<void> createEvent(Map<String, dynamic> body) => _dio.post<void>('/merchant/events', data: body);
  Future<void> deleteEvent(String id) => _dio.delete<void>('/merchant/events/$id');

  Future<List<Map<String, dynamic>>> prices(String poiId) async => ((await _dio.get<List<dynamic>>('/merchant/pois/$poiId/prices')).data ?? []).cast<Map<String, dynamic>>();
  Future<void> addPrice(String poiId, Map<String, dynamic> body) => _dio.post<void>('/merchant/pois/$poiId/prices', data: body);
  Future<void> deletePrice(String poiId, String priceId) => _dio.delete<void>('/merchant/pois/$poiId/prices/$priceId');
}

final merchantApiProvider = Provider((ref) => MerchantApi(ref.watch(dioProvider)));
