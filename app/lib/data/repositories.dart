import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/auth/auth_controller.dart';
import '../shared/models/itinerary.dart';
import '../shared/models/poi.dart';
import '../shared/models/trip_request.dart';
import '../shared/models/wallet.dart';
import 'catalog_api.dart';
import 'merchant_store.dart';
import 'pois.dart';
import 'trip_engine.dart';
import 'trip_sync.dart';

// ---------------------------------------------------------------------------
// Giao diện repository — màn hình chỉ phụ thuộc các interface này.
// Hiện dùng bản MOCK (chạy offline với dữ liệu mẫu); khi có FastAPI chỉ cần viết bản Api* và đổi provider.
// ---------------------------------------------------------------------------

abstract class TripRepository {
  Future<Itinerary> generate(TripRequest request);
}

abstract class FeedRepository {
  Future<List<Poi>> loadFeed();
}

class MockFeedRepository implements FeedRepository {
  @override
  Future<List<Poi>> loadFeed() async {
    return [...allPois, ...extraPois]; // gồm cả địa điểm đối tác đã được duyệt
  }
}

class MockTripRepository implements TripRepository {
  @override
  Future<Itinerary> generate(TripRequest request) async {
    await Future<void>.delayed(const Duration(milliseconds: 2600)); // giả lập agent đang chạy
    return generateItinerary(request, id: DateTime.now().microsecondsSinceEpoch.toString());
  }
}

class CatalogTripRepository implements TripRepository {
  CatalogTripRepository(this._api);
  final CatalogApi _api;

  @override
  Future<Itinerary> generate(TripRequest request) async {
    final catalog = await _api.list('/pois');
    return generateItinerary(request,
        id: DateTime.now().microsecondsSinceEpoch.toString(), catalog: catalog);
  }
}

final tripRepositoryProvider = Provider<TripRepository>((ref) => ref.watch(liveCatalogProvider)
    ? CatalogTripRepository(ref.watch(catalogApiProvider))
    : MockTripRepository());
class ApiFeedRepository implements FeedRepository {
  ApiFeedRepository(this._api);
  final CatalogApi _api;

  @override
  Future<List<Poi>> loadFeed() => _api.list('/pois');
}

final feedRepositoryProvider = Provider<FeedRepository>((ref) => ref.watch(liveCatalogProvider)
    ? ApiFeedRepository(ref.watch(catalogApiProvider))
    : MockFeedRepository());
final feedProvider = FutureProvider<List<Poi>>((ref) {
  ref.watch(merchantPlacesProvider); // địa điểm mới được duyệt -> làm mới feed
  return ref.watch(feedRepositoryProvider).loadFeed();
});

// ---------------------------------------------------------------------------
// Chuyến đi: mọi thao tác sửa đều đi qua [mutate] để có hoàn tác (Undo).
// ---------------------------------------------------------------------------

class TripsController extends Notifier<List<Itinerary>> {
  final _undo = <String, List<Itinerary>>{};
  int _accountGeneration = 0;
  Future<void> _writes = Future.value();
  final _changed = <String>{};
  bool _live = false;

  // Cờ dev: --dart-define=SEED_DEMO_TRIP=true tạo sẵn 1 chuyến đi (chụp ảnh/demo nhanh), mặc định tắt.
  static const _seedDemo = bool.fromEnvironment('SEED_DEMO_TRIP');

  @override
  List<Itinerary> build() {
    final generation = ++_accountGeneration;
    final account = ref.watch(authProvider.select((value) => value.user?.id));
    _live = ref.watch(liveCatalogProvider) && account != null;
    _undo.clear();
    _changed.clear();
    _writes = Future.value();
    if (_live) {
      Future.microtask(() => _restore(generation));
      return const [];
    }
    if (!_seedDemo) return const [];
    var start = DateTime.now().add(const Duration(days: 3));
    while (start.weekday != DateTime.saturday) {
      start = start.add(const Duration(days: 1)); // bắt đầu từ thứ Bảy để có sự kiện cầu Rồng
    }
    return [
      generateItinerary(
        TripRequest(adults: 2, childrenAges: const [4], interests: const {'food', 'beach', 'culture'}, budgetTotal: 20000000, startDate: start, endDate: start.add(const Duration(days: 2))),
        id: 'demo',
      ),
    ];
  }

  Future<void> _restore(int generation) async {
    if (!ref.mounted || generation != _accountGeneration) return;
    try {
      final data = await ref.read(dioProvider).get<List<dynamic>>('/trips');
      if (data.data!.isEmpty) return;
      if (!ref.mounted || generation != _accountGeneration) return;
      await ref.read(catalogApiProvider).list('/pois');
      final stored = data.data!.cast<Map<String, dynamic>>().map(tripFromSnapshot);
      if (ref.mounted && generation == _accountGeneration) {
        state = [...state, ...stored.where((trip) => !_changed.contains(trip.id))];
      }
    } catch (_) {
      // Keep edits made in the current view if the initial request fails.
    }
  }

  Future<void> _write(String id, {Itinerary? trip}) {
    _changed.add(id);
    if (!_live) return Future.value();
    final generation = _accountGeneration;
    final request = _writes.then((_) async {
      if (!ref.mounted || generation != _accountGeneration) return;
      final api = ref.read(dioProvider);
      if (trip == null) {
        await api.delete<void>('/trips/$id');
      } else {
        await api.put<void>('/trips/$id', data: tripSnapshot(trip));
      }
    });
    _writes = request.catchError((Object _) {});
    return request;
  }

  Itinerary? byId(String id) => state.where((t) => t.id == id).firstOrNull;

  Future<void> add(Itinerary t) async {
    final generation = _accountGeneration;
    await _write(t.id, trip: t);
    if (ref.mounted && generation == _accountGeneration) {
      state = [t, ...state.where((trip) => trip.id != t.id)];
    }
  }

  void remove(String id) {
    final before = byId(id);
    state = state.where((t) => t.id != id).toList();
    final generation = _accountGeneration;
    _write(id).catchError((Object _) {
      if (before != null && ref.mounted && generation == _accountGeneration && byId(id) == null) {
        state = [before, ...state];
      }
    });
  }

  void _persistChange(Itinerary before, Itinerary next) {
    final generation = _accountGeneration;
    _write(next.id, trip: next).catchError((Object _) {
      if (ref.mounted && generation == _accountGeneration && identical(byId(next.id), next)) {
        state = [for (final trip in state) trip.id == next.id ? before : trip];
      }
    });
  }

  /// Áp dụng thay đổi và lưu bản cũ để hoàn tác.
  void mutate(String id, Itinerary Function(Itinerary) change) {
    final cur = byId(id);
    if (cur == null) return;
    final next = change(cur);
    (_undo[id] ??= []).add(cur);
    if (_undo[id]!.length > 20) _undo[id]!.removeAt(0);
    state = [for (final t in state) t.id == id ? next : t];
    _persistChange(cur, next);
  }

  bool canUndo(String id) => (_undo[id] ?? const []).isNotEmpty;

  void undo(String id) {
    final stack = _undo[id];
    if (stack == null || stack.isEmpty) return;
    final current = byId(id);
    if (current == null) return;
    final prev = stack.removeLast();
    state = [for (final t in state) t.id == id ? prev : t];
    _persistChange(current, prev);
  }

  // --- sửa lịch ---
  void addPoi(String id, int day, String poiId) => mutate(id, (t) => addPoiToDay(t, day, poiId));

  void removeItem(String id, int day, String itemId) => mutate(id, (t) {
        final d = t.days[day];
        return withDays(t, [for (var i = 0; i < t.days.length; i++) i == day ? d.copyWith(items: d.items.where((x) => x.id != itemId).toList()) : t.days[i]]);
      });

  void reorder(String id, int day, int oldIndex, int newIndex) => mutate(id, (t) {
        final d = t.days[day];
        final list = [...d.items];
        final moved = list.removeAt(oldIndex);
        list.insert(newIndex, moved); // newIndex đã được điều chỉnh bởi onReorderItem
        return withDays(t, [for (var i = 0; i < t.days.length; i++) i == day ? d.copyWith(items: list) : t.days[i]]);
      });

  void toggleLock(String id, int day, String itemId) => mutate(id, (t) {
        final d = t.days[day];
        return t.copyWith(days: [
          for (var i = 0; i < t.days.length; i++)
            i == day ? d.copyWith(items: [for (final x in d.items) x.id == itemId ? x.copyWith(isLocked: !x.isLocked) : x]) : t.days[i],
        ]);
      });

  void replaceItem(String id, String itemId, String toPoiId) => mutate(id, (t) => replaceItemPoi(t, itemId, toPoiId));

  void markBooked(String id, String poiId) => mutate(id, (t) => t.copyWith(days: [
        for (final d in t.days) d.copyWith(items: [for (final x in d.items) x.poiId == poiId ? x.copyWith(booked: true) : x]),
      ]));

  // --- ngân sách ---
  void addExpense(String id, ExpenseCategory category, int amount, String note, {String source = 'manual'}) => mutate(
      id, (t) => t.copyWith(expenses: [Expense(id: DateTime.now().microsecondsSinceEpoch.toString(), category: category, amount: amount, note: note, at: DateTime.now(), source: source), ...t.expenses]));

  void removeExpense(String id, String expenseId) => mutate(id, (t) => t.copyWith(expenses: t.expenses.where((e) => e.id != expenseId).toList()));

  void applySwaps(String id, List<Swap> swaps) => mutate(id, (t) {
        var out = t;
        for (final s in swaps) {
          out = replaceItemPoi(out, s.itemId, s.to.id);
        }
        return out;
      });

  // --- thích ứng thời tiết/sự kiện ---
  /// Công cụ demo: giả lập mưa lớn một ngày → agent phát hiện xung đột và đề xuất đổi lịch.
  /// Trả về false nếu ngày đó không có điểm ngoài trời cần đổi.
  bool simulateRain(String id, int day) {
    final cur = byId(id);
    if (cur == null) return false;
    final rainy = cur.copyWith(days: [for (var i = 0; i < cur.days.length; i++) i == day ? cur.days[i].copyWith(rainy: true) : cur.days[i]]);
    final proposal = buildRainProposal(rainy, day);
    mutate(id, (_) => rainy.copyWith(proposals: [?proposal, ...rainy.proposals.where((p) => !(p.trigger == 'weather' && p.dayIndex == day && p.status == ProposalStatus.pending))]));
    return proposal != null;
  }

  void clearRain(String id, int day) => mutate(id, (t) => t.copyWith(
        days: [for (var i = 0; i < t.days.length; i++) i == day ? t.days[i].copyWith(rainy: false) : t.days[i]],
        proposals: t.proposals.where((p) => !(p.trigger == 'weather' && p.dayIndex == day && p.status == ProposalStatus.pending)).toList(),
      ));

  void resolveProposal(String id, String proposalId, {required bool accept}) => mutate(id, (t) {
        final p = t.proposals.firstWhere((x) => x.id == proposalId);
        var out = accept ? applyProposal(t, p) : t;
        out = out.copyWith(proposals: [for (final x in out.proposals) x.id == proposalId ? x.withStatus(accept ? ProposalStatus.accepted : ProposalStatus.rejected) : x]);
        return out;
      });
}

final tripsProvider = NotifierProvider<TripsController, List<Itinerary>>(TripsController.new);

/// Lấy một chuyến đi theo id (null nếu không còn).
final tripProvider = Provider.family<Itinerary?, String>((ref, id) => ref.watch(tripsProvider).where((t) => t.id == id).firstOrNull);

// ---------------------------------------------------------------------------
// Đã lưu, ví vé/voucher
// ---------------------------------------------------------------------------

class SavedController extends Notifier<Set<String>> {
  int _generation = 0;
  Future<void>? _loading;
  final _pending = <String>{};

  @override
  Set<String> build() {
    final generation = ++_generation;
    _pending.clear();
    final user = ref.watch(authProvider.select((auth) => auth.user?.id));
    if (ref.watch(liveCatalogProvider) && user != null) {
      final api = ref.watch(catalogApiProvider);
      _loading = Future.microtask(() async {
        try {
          final saved = await api.list('/saved');
          if (ref.mounted && generation == _generation) state = saved.map((p) => p.id).toSet();
        } catch (_) {
          // The next manual action can retry using the server's idempotent endpoints.
        }
      });
    } else {
      _loading = null;
    }
    return const {};
  }

  Future<void> toggle(String id) async {
    final generation = _generation;
    if (!_pending.add(id)) return;
    await _loading;
    if (!ref.mounted || generation != _generation) return;
    final wasSaved = state.contains(id);
    state = wasSaved ? ({...state}..remove(id)) : {...state, id};
    try {
      if (ref.read(liveCatalogProvider)) {
        await ref.read(catalogApiProvider).setSaved(id, !wasSaved);
      }
    } catch (_) {
      if (ref.mounted && generation == _generation) {
        state = wasSaved ? {...state, id} : ({...state}..remove(id));
      }
    } finally {
      if (generation == _generation) _pending.remove(id);
    }
  }
}

final savedProvider = NotifierProvider<SavedController, Set<String>>(SavedController.new);

class Wallet {
  const Wallet({this.tickets = const [], this.vouchers = const []});
  final List<Ticket> tickets;
  final List<ClaimedVoucher> vouchers;
  int get count => tickets.length + vouchers.length;
}

class WalletController extends Notifier<Wallet> {
  @override
  Wallet build() => const Wallet();

  Ticket buyTicket({required String poiId, required DateTime date, required String slot, required int adults, required int children, required int total}) {
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final t = Ticket(id: id, poiId: poiId, date: date, slot: slot, adults: adults, children: children, total: total, code: 'DNTRIP-$poiId-${id.substring(id.length - 8)}');
    state = Wallet(tickets: [t, ...state.tickets], vouchers: state.vouchers);
    return t;
  }

  bool hasVoucher(String poiId) => state.vouchers.any((v) => v.poiId == poiId);

  void claimVoucher(String poiId, String code) {
    if (hasVoucher(poiId)) return;
    state = Wallet(
      tickets: state.tickets,
      vouchers: [ClaimedVoucher(id: DateTime.now().microsecondsSinceEpoch.toString(), poiId: poiId, code: code, expires: DateTime.now().add(const Duration(days: 30))), ...state.vouchers],
    );
  }
}

final walletProvider = NotifierProvider<WalletController, Wallet>(WalletController.new);

// ---------------------------------------------------------------------------
// Thông báo: suy ra từ đề xuất của agent + vài bản tin mẫu
// ---------------------------------------------------------------------------

class AppNotification {
  const AppNotification({required this.kind, required this.title, required this.body, this.tripId, this.proposalId});
  final String kind; // weather | event | voucher | system
  final String title;
  final String body;
  final String? tripId;
  final String? proposalId;
}

final notificationsProvider = Provider<List<AppNotification>>((ref) {
  final trips = ref.watch(tripsProvider);
  final live = ref.watch(liveCatalogProvider);
  final events = live ? ref.watch(catalogEventsProvider).value ?? const [] : const [];
  return [
    for (final t in trips)
      for (final p in t.pendingProposals) AppNotification(kind: p.trigger, title: p.title, body: p.reason, tripId: t.id, proposalId: p.id),
    if (live)
      for (final event in events)
        AppNotification(
          kind: 'event',
          title: event['title'] as String,
          body: [event['date'], event['from']].whereType<String>().join(' · '),
        )
    else
      const AppNotification(kind: 'event', title: 'Dragon Bridge show this weekend', body: 'Fire & water show · Sat–Sun 21:00'),
    const AppNotification(kind: 'voucher', title: '15% off at Ba Mua Mi Quang', body: 'Valid for lunch, 10:00–14:00. Claim it on the place page.'),
  ];
});
