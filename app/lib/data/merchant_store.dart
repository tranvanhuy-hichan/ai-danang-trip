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
    this.rejectReason,
    this.views = 0,
    this.saves = 0,
    this.adds = 0,
  });

  final String? id; // null khi chưa lưu
  final String? slug;
  final String name;
  final String type; // restaurant | cafe | attraction | craft_village
  final String address;
  final String description;
  final List<String> photos; // URL Cloudinary; ảnh đầu là ảnh bìa
  final String open;
  final String close;
  final int priceLevel;
  final Set<String> amenities;
  final PlaceStatus status;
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
        rejectReason: j['reject_reason'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'type': type,
        'address': address,
        'description': description,
        'price_level': priceLevel,
        'open': open,
        'close': close,
        'amenities': amenities.toList(),
        'photos': photos,
      };
}

class PlacesApi {
  PlacesApi(this._dio);
  final Dio _dio;

  Future<List<MerchantPlace>> mine() async {
    final r = await _dio.get<List<dynamic>>('/places/mine');
    return r.data!.map((e) => MerchantPlace.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<MerchantPlace> save(MerchantPlace p) async {
    final r = p.id == null
        ? await _dio.post<Map<String, dynamic>>('/places', data: p.toJson())
        : await _dio.put<Map<String, dynamic>>('/places/${p.id}', data: p.toJson());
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

  Future<void> save(MerchantPlace p) async {
    final saved = await ref.read(placesApiProvider).save(p);
    state = [saved, ...state.where((x) => x.id != saved.id)];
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
