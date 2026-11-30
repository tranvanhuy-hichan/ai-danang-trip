import 'package:danangtrip_app/data/merchant_store.dart';
import 'package:danangtrip_app/core/auth/auth_api.dart';
import 'package:danangtrip_app/core/auth/token_store.dart';
import 'package:danangtrip_app/core/l10n/locale_controller.dart';
import 'package:danangtrip_app/data/catalog_api.dart';
import 'package:danangtrip_app/data/repositories.dart';
import 'package:danangtrip_app/features/chat/chat_screen.dart';
import 'package:danangtrip_app/main.dart';
import 'package:danangtrip_app/shared/models/itinerary.dart';
import 'package:danangtrip_app/shared/widgets/photo.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// AuthApi giả: các email đặc biệt mô phỏng lỗi của máy chủ.
class FakeAuthApi implements AuthApi {
  final calls = <String>[];

  AuthSession _session({String email = 'demo@x.com', bool guest = false, String role = 'tourist', String? name}) => AuthSession(
        accessToken: 'access-1',
        refreshToken: 'refresh-1',
        user: AuthUser(id: 'u1', email: guest ? null : email, displayName: name ?? (guest ? null : 'Demo'), role: role, language: 'en', avatarUrl: null, isGuest: guest),
      );

  @override
  Future<AuthSession> login({required String email, required String password}) async {
    calls.add('login:$email');
    if (email == 'bad@x.com') throw const AuthException('invalid_credentials');
    if (email == 'down@x.com') throw const AuthException('network');
    return _session(email: email);
  }

  @override
  Future<AuthSession> register({required String name, required String email, required String password, required String role, required String language}) async {
    calls.add('register:$email:$role');
    if (email == 'taken@x.com') throw const AuthException('email_taken');
    return _session(email: email, role: role, name: name);
  }

  @override
  Future<AuthSession> guest({required String language}) async {
    calls.add('guest');
    return _session(guest: true);
  }

  @override
  Future<AuthSession> refresh(String refreshToken) async {
    calls.add('refresh');
    if (refreshToken != 'valid-refresh') throw const AuthException('invalid_refresh_token');
    return _session();
  }

  @override
  Future<AuthSession> google({required String idToken, required String role, required String language}) async => _session();

  @override
  Future<void> logout(String refreshToken) async => calls.add('logout');

  @override
  Future<String?> forgotPassword(String email) async {
    calls.add('forgot:$email');
    return 'dev-reset-token';
  }

  @override
  Future<void> resetPassword({required String token, required String newPassword}) async {
    calls.add('reset:$token');
  }
}

class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this.token]);
  String? token;

  @override
  Future<void> clear() async => token = null;
  @override
  Future<String?> readRefreshToken() async => token;
  @override
  Future<void> saveRefreshToken(String t) async => token = t;
}

class ThrowingTokenStore implements TokenStore {
  @override
  Future<void> clear() async => throw StateError('storage unavailable');
  @override
  Future<String?> readRefreshToken() async => throw StateError('storage unavailable');
  @override
  Future<void> saveRefreshToken(String t) async => throw StateError('storage unavailable');
}

Future<Widget> pumpApp({String? locale, FakeAuthApi? api, TokenStore? store, List<Itinerary> trips = const [], PlacesApi? places}) async {
  cloudinaryEnabled = false;
  SharedPreferences.setMockInitialValues({'locale': ?locale});
  final prefs = await SharedPreferences.getInstance();
  return ProviderScope(
    overrides: [
      sharedPrefsProvider.overrideWithValue(prefs),
      demoChatProvider.overrideWithValue(true),
      liveCatalogProvider.overrideWithValue(false),
      authApiProvider.overrideWithValue(api ?? FakeAuthApi()),
      tokenStoreProvider.overrideWithValue(store ?? MemoryTokenStore()),
      if (places != null) placesApiProvider.overrideWithValue(places),
      if (trips.isNotEmpty) tripsProvider.overrideWith(() => SeededTrips(trips)),
    ],
    child: const DanangTripApp(),
  );
}


/// Bộ điều khiển chuyến đi có sẵn dữ liệu (bỏ qua bước nhập wizard khi kiểm thử các luồng sau đó).
class SeededTrips extends TripsController {
  SeededTrips(this.seed);
  final List<Itinerary> seed;

  @override
  List<Itinerary> build() => seed;
}


/// API địa điểm trong bộ nhớ: kiểm thử thêm/sửa/xoá/duyệt mà không cần máy chủ.
class FakePlacesApi extends PlacesApi {
  FakePlacesApi(this.rows) : super(Dio());
  List<MerchantPlace> rows;

  @override
  Future<List<MerchantPlace>> mine() async => List.of(rows);

  @override
  Future<MerchantPlace> save(MerchantPlace p) async {
    final saved = MerchantPlace(id: p.id ?? 'new-${rows.length}', slug: 'slug', name: p.name, type: p.type, address: p.address, description: p.description, photos: p.photos, open: p.open, close: p.close, priceLevel: p.priceLevel, amenities: p.amenities);
    rows = [saved, ...rows.where((x) => x.id != saved.id)];
    return saved;
  }

  @override
  Future<void> delete(String id) async => rows = rows.where((p) => p.id != id).toList();
}
