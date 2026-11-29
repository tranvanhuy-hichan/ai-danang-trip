import 'dart:math';

import '../shared/lang.dart';
import '../shared/models/itinerary.dart';
import '../shared/models/poi.dart';
import '../shared/models/trip_request.dart';
import 'pois.dart';

// =====================================================================================
// Bộ máy lập lịch (xác định, không dùng LLM): chấm điểm → chọn → xếp giờ → kiểm tra.
// Mô phỏng các skill S-score-poi / S-schedule-day / S-find-alternative / S-detect-conflicts
// của Planner Agent (docs/architecture/03-kien-truc-agent.md). Khi có backend, thay bằng API.
// =====================================================================================

String fmtTime(int minutes) => '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

double _km(Poi a, Poi b) {
  const r = 6371.0;
  double rad(double d) => d * pi / 180;
  final dLat = rad(b.lat - a.lat), dLng = rad(b.lng - a.lng);
  final h = pow(sin(dLat / 2), 2) + cos(rad(a.lat)) * cos(rad(b.lat)) * pow(sin(dLng / 2), 2);
  return 2 * r * asin(sqrt(h));
}

/// Quãng đường (km) đường chim bay giữa hai địa điểm.
double distanceKm(Poi a, Poi b) => _km(a, b);

/// Thời gian di chuyển ước tính (phút): ~28 km/h trong nội thành + 4 phút lên/xuống xe.
int travelMinutesBetween(Poi a, Poi b) => max(5, (_km(a, b) / 28 * 60).round() + 4);

/// Chi phí cho cả nhóm (VND). Có vé: vé + ăn/chi tiêu; không vé: theo mức giá mỗi người (trẻ em ≈ 60%).
({int min, int max}) costFor(Poi p, int adults, int children) {
  int round1k(double v) => (v / 1000).round() * 1000;
  final eq = adults + children * 0.6;
  var lo = round1k(p.costPerPerson.$1 * eq);
  var hi = round1k(p.costPerPerson.$2 * eq);
  final t = p.ticket;
  if (t != null) {
    final ticket = adults * t.adult + children * t.child;
    lo += ticket;
    hi += ticket;
  }
  return (min: lo, max: hi);
}

const _tagLabel = <String, LText>{
  'food': LText('food', 'ẩm thực'),
  'beach': LText('beaches', 'biển'),
  'culture': LText('culture', 'văn hoá'),
  'history': LText('history', 'lịch sử'),
  'nature': LText('nature', 'thiên nhiên'),
  'nightlife': LText('nightlife', 'về đêm'),
  'shopping': LText('shopping', 'mua sắm'),
  'relax': LText('relaxing', 'nghỉ dưỡng'),
  'adventure': LText('adventure', 'khám phá'),
  'photo': LText('photo spots', 'check-in'),
  'family': LText('family fun', 'vui chơi gia đình'),
};

LText _reasonFor(Poi p, TripRequest r, {bool weekend = false, bool rainy = false}) {
  final en = <String>[], vi = <String>[];
  final matched = p.tags.where(r.interests.contains).toList();
  if (matched.isNotEmpty) {
    final l = _tagLabel[matched.first]!;
    en.add('Matches your interest in ${l.en}');
    vi.add('Khớp sở thích ${l.vi}');
  }
  if ((r.hasToddler || r.children > 0) && p.familyScore >= 75) {
    en.add('good for young children');
    vi.add('phù hợp trẻ nhỏ');
  }
  if (r.stroller && p.accessScore >= 65) {
    en.add('easy with a stroller');
    vi.add('dễ đi xe đẩy');
  }
  if (rainy && !p.isOutdoor) {
    en.add('indoors, safe from the rain');
    vi.add('trong nhà, tránh mưa');
  }
  if (weekend && p.event != null) {
    en.add(p.event!.en);
    vi.add(p.event!.vi ?? p.event!.en);
  }
  if (en.isEmpty) {
    en.add('Well rated (${p.rating}) and close to your other stops');
    vi.add('Đánh giá tốt (${p.rating}) và gần các điểm khác');
  }
  String cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
  return LText(cap(en.join(' · ')), cap(vi.join(' · ')));
}

ItineraryItem makeItem({required String id, required Poi poi, required int startMin, required int adults, required int children, ItemType? type, LText? reason, int? travel, int? duration, int? fixedStart}) {
  final c = costFor(poi, adults, children);
  return ItineraryItem(
    id: id,
    poiId: poi.id,
    type: type ?? ((poi.type == 'restaurant') ? ItemType.meal : ItemType.visit),
    startMin: startMin,
    durationMin: duration ?? poi.durationMin,
    costMin: c.min,
    costMax: c.max,
    reason: reason,
    travelMinutes: travel,
    fixedStartMin: fixedStart,
  );
}

// ---------------------------------------------------------------------------------------
// Sinh lịch trình
// ---------------------------------------------------------------------------------------

double _score(Poi p, TripRequest r, Set<String> used, {bool weekend = false}) {
  var s = p.rating;
  for (final t in p.tags) {
    if (r.interests.contains(t)) s += 3;
  }
  if (r.hasToddler || r.children > 0) s += p.familyScore / 40;
  if (r.stroller) s += (p.accessScore - 50) / 25;
  if (r.pace == Pace.relaxed && p.durationMin > 240) s -= 2;
  if (used.contains(p.id)) s -= 6;
  final days = max(1, r.numDays == 0 ? 3 : r.numDays);
  final perPersonPerDay = r.budgetTotal / days / max(1, r.adults + r.children);
  if (perPersonPerDay < 700000 && p.priceLevel >= 4) s -= 4;
  if (weekend && p.event != null) s += 10; // sự kiện cuối tuần
  return s;
}

Poi _best(Iterable<Poi> pool, TripRequest r, Set<String> used, {bool weekend = false}) {
  final list = pool.toList()..sort((a, b) => _score(b, r, used, weekend: weekend).compareTo(_score(a, r, used, weekend: weekend)));
  return list.first;
}

bool _isFood(Poi p) => p.type == 'restaurant' || p.type == 'market';

/// Ràng buộc cứng (F16): có xe đẩy/hạn chế vận động thì loại địa điểm khó tiếp cận.
const minAccessWithStroller = 50;
bool _accessible(Poi p, bool stroller) => !stroller || p.accessScore >= minAccessWithStroller;
const _nightOnly = {'han-river', 'dragon-bridge'};

Itinerary generateItinerary(TripRequest r, {required String id, List<Poi> catalog = allPois}) {
  final start = r.startDate ?? DateTime.now();
  final n = r.numDays == 0 ? 3 : r.numDays;
  final used = <String>{};
  var seq = 0;
  String nid() => '$id-${seq++}';

  // Ngày đi Bà Nà (cả ngày) nếu thích thiên nhiên/khám phá/gia đình và đi ≥ 3 ngày
  final wantsBaNa = n >= 3 && _accessible(poiById('ba-na'), r.stroller) && (r.interests.any({'nature', 'adventure', 'family'}.contains) || r.children > 0);
  final baNaDay = wantsBaNa ? (n >= 4 ? 2 : 1) : -1;
  final wantsHoiAn = n >= 2 && _accessible(poiById('hoi-an'), r.stroller) && r.interests.any({'culture', 'history', 'photo', 'food'}.contains);
  final hoiAnDay = wantsHoiAn ? (baNaDay == 1 ? min(n - 1, 2) : 1) : -1;

  final days = <ItineraryDay>[];
  for (var d = 0; d < n; d++) {
    final date = start.add(Duration(days: d));
    final weekend = date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;
    final items = <ItineraryItem>[];
    Poi? prev;

    void add(Poi p, int startMin, {int? duration, int? fixed, ItemType? type}) {
      final travel = prev == null ? null : travelMinutesBetween(prev!, p);
      final s = prev == null ? startMin : max(startMin, items.last.endMin + travel!);
      items.add(makeItem(id: nid(), poi: p, startMin: s, adults: r.adults, children: r.children, reason: _reasonFor(p, r, weekend: weekend), travel: travel, duration: duration, fixedStart: fixed, type: type));
      used.add(p.id);
      prev = p;
    }

    final morningPool = catalog.where((p) => _accessible(p, r.stroller) && !_isFood(p) && !_nightOnly.contains(p.id) && p.id != 'hoi-an' && p.id != 'ba-na');
    final lunchPool = catalog.where((p) => _accessible(p, r.stroller) && (p.type == 'restaurant' || p.id == 'han-market'));
    final afternoonPool = catalog.where((p) => _accessible(p, r.stroller) && !_nightOnly.contains(p.id) && p.id != 'ba-na' && p.id != 'hoi-an' && p.type != 'restaurant');
    final eveningPool = catalog.where((p) => _accessible(p, r.stroller) && _nightOnly.contains(p.id));

    String theme;
    if (d == baNaDay) {
      theme = 'Mountain day';
      add(poiById('ba-na'), 8 * 60 + 30, duration: 420);
    } else {
      final inHoiAn = d == hoiAnDay;
      theme = inHoiAn ? 'Hoi An day' : (d.isEven ? 'Culture & sea' : 'Local flavours');
      add(_best(morningPool, r, used, weekend: weekend), 9 * 60, duration: 120);
      add(_best(lunchPool, r, used), 12 * 60, duration: 75, type: ItemType.meal);
      if (inHoiAn) {
        add(poiById('hoi-an'), 14 * 60 + 30, duration: 300);
      } else {
        add(_best(afternoonPool, r, used, weekend: weekend), 15 * 60, duration: 150);
      }
    }
    // Buổi tối: chỉ thêm nếu còn kịp; cuối tuần ưu tiên cầu Rồng (phun lửa 21:00)
    final evening = _best(eveningPool, r, used, weekend: weekend);
    final travelToEve = travelMinutesBetween(prev!, evening);
    final eveStart = evening.id == 'dragon-bridge' ? (20 * 60 + 30) : (19 * 60 + 30);
    if (items.last.endMin + travelToEve <= eveStart) {
      add(evening, eveStart, duration: evening.id == 'dragon-bridge' ? 90 : 90, fixed: evening.id == 'dragon-bridge' && weekend ? eveStart : null);
    }
    days.add(ItineraryDay(date: date, theme: theme, items: items));
  }

  var trip = Itinerary(
    id: id,
    title: 'Da Nang · $n ${n == 1 ? 'day' : 'days'}',
    days: days,
    budget: r.budgetTotal,
    adults: r.adults,
    children: r.childrenAges.length,
    stroller: r.stroller,
  );
  trip = trip.copyWith(proposals: [for (var d = 0; d < n; d++) ...?_eventProposal(trip, d)]);
  return trip;
}

// ---------------------------------------------------------------------------------------
// Tính lại giờ & kiểm tra xung đột
// ---------------------------------------------------------------------------------------

List<ItineraryItem> recalcItems(List<ItineraryItem> items, {int dayStart = 9 * 60}) {
  final out = <ItineraryItem>[];
  Poi? prev;
  for (final it in items) {
    final poi = poiById(it.poiId);
    final travel = prev == null ? null : travelMinutesBetween(prev, poi);
    var start = prev == null ? (it.fixedStartMin ?? dayStart) : out.last.endMin + travel!;
    if (it.type == ItemType.meal && start < 11 * 60 + 30) start = 11 * 60 + 30; // bữa trưa không sớm hơn 11:30
    if (it.fixedStartMin != null && start < it.fixedStartMin!) start = it.fixedStartMin!;
    out.add(it.copyWith(startMin: start, travelMinutes: () => travel));
    prev = poi;
  }
  return out;
}

enum Warning { closedBefore, closedAfter, overlapsFixed }

List<Warning> warningsFor(ItineraryItem it) {
  final p = poiById(it.poiId);
  final w = <Warning>[];
  final open = p.openMinutes, close = p.closeMinutes;
  if (open != null && it.startMin < open) w.add(Warning.closedBefore);
  if (close != null && it.endMin > close) w.add(Warning.closedAfter);
  if (it.fixedStartMin != null && it.startMin > it.fixedStartMin!) w.add(Warning.overlapsFixed);
  return w;
}

// ---------------------------------------------------------------------------------------
// Thời tiết (mẫu) & sự kiện
// ---------------------------------------------------------------------------------------

Weather weatherForDate(DateTime date, {bool rainy = false}) {
  if (rainy) return const Weather(summary: 'Heavy rain', summaryVi: 'Mưa lớn', tempC: 26, rainChance: 85, rainy: true);
  final d = date.day;
  if (d % 5 == 0) return Weather(summary: 'Partly cloudy', summaryVi: 'Có mây', tempC: 29, rainChance: 25 + d % 3 * 5, rainy: false);
  return Weather(summary: 'Sunny', summaryVi: 'Nắng', tempC: 30 + d % 3, rainChance: 5 + d % 4 * 5, rainy: false);
}

Weather weatherFor(ItineraryDay day) => weatherForDate(day.date, rainy: day.rainy);

/// Sự kiện địa phương diễn ra ở địa điểm này vào ngày đó (vd. cầu Rồng phun lửa T7/CN).
LText? eventFor(Poi p, DateTime date) {
  if (p.id == 'dragon-bridge' && (date.weekday == DateTime.saturday || date.weekday == DateTime.sunday)) return p.event;
  return null;
}

/// Gợi ý thêm sự kiện: cuối tuần mà lịch chưa có cầu Rồng.
List<Proposal>? _eventProposal(Itinerary trip, int dayIndex) {
  final day = trip.days[dayIndex];
  if (!day.isWeekend || day.items.any((i) => i.poiId == 'dragon-bridge')) return null;
  final p = poiById('dragon-bridge');
  return [
    Proposal(
      id: '${trip.id}-ev$dayIndex',
      dayIndex: dayIndex,
      trigger: 'event',
      title: 'Fire & water show tonight',
      reason: '${p.event!.en}. Add it to Day ${dayIndex + 1}?',
      source: 'Local events calendar',
      changes: const [ProposalChange(toPoiId: 'dragon-bridge')],
    ),
  ];
}

/// Mưa lớn ngày [dayIndex] → đề xuất thay các điểm ngoài trời bằng điểm trong nhà. Trả null nếu không cần.
Proposal? buildRainProposal(Itinerary trip, int dayIndex) {
  final day = trip.days[dayIndex];
  final tripPois = {for (final d in trip.days) for (final i in d.items) i.poiId};
  final changes = <ProposalChange>[];
  final chosen = <String>{};
  for (final it in day.items) {
    final p = poiById(it.poiId);
    if (!p.isOutdoor || it.isLocked) continue;
    final pool = allPois.where((c) => !c.isOutdoor && !chosen.contains(c.id) && c.id != p.id && (it.type == ItemType.meal ? _isFood(c) : !_isFood(c))).toList()
      ..sort((a, b) {
        final ua = tripPois.contains(a.id) ? 1 : 0, ub = tripPois.contains(b.id) ? 1 : 0;
        return ua != ub ? ua - ub : b.rating.compareTo(a.rating);
      });
    if (pool.isEmpty) continue;
    chosen.add(pool.first.id);
    changes.add(ProposalChange(itemId: it.id, toPoiId: pool.first.id));
  }
  if (changes.isEmpty) return null;
  return Proposal(
    id: '${trip.id}-rain$dayIndex-${DateTime.now().microsecondsSinceEpoch}',
    dayIndex: dayIndex,
    trigger: 'weather',
    title: 'Heavy rain expected on Day ${dayIndex + 1}',
    reason: 'Rain chance 85% in the afternoon. Swap ${changes.length} outdoor ${changes.length == 1 ? 'stop' : 'stops'} for indoor places.',
    source: 'OpenWeather forecast (demo)',
    changes: changes,
  );
}

// ---------------------------------------------------------------------------------------
// Thao tác trên lịch trình
// ---------------------------------------------------------------------------------------

Itinerary withDays(Itinerary t, List<ItineraryDay> days) => t.copyWith(days: [for (final d in days) d.copyWith(items: recalcItems(d.items))]);

Itinerary replaceItemPoi(Itinerary t, String itemId, String toPoiId) {
  final poi = poiById(toPoiId);
  return withDays(t, [
    for (final d in t.days)
      d.copyWith(items: [
        for (final i in d.items)
          if (i.id == itemId)
            makeItem(id: i.id, poi: poi, startMin: i.startMin, adults: t.adults, children: t.children, type: i.type, reason: _reasonFor(poi, _asRequest(t), weekend: d.isWeekend, rainy: d.rainy), travel: i.travelMinutes)
          else
            i,
      ]),
  ]);
}

TripRequest _asRequest(Itinerary t) => TripRequest(adults: t.adults, childrenAges: List.filled(t.children, 5), stroller: t.stroller, interests: const {});

Itinerary addPoiToDay(Itinerary t, int dayIndex, String poiId, {int? atIndex}) {
  final poi = poiById(poiId);
  final day = t.days[dayIndex];
  final id = '${t.id}-n${DateTime.now().microsecondsSinceEpoch}';
  final fixed = poiId == 'dragon-bridge' && day.isWeekend ? 20 * 60 + 30 : null;
  final item = makeItem(
    id: id, poi: poi, startMin: day.items.isEmpty ? 9 * 60 : day.items.last.endMin, adults: t.adults, children: t.children,
    reason: _reasonFor(poi, _asRequest(t), weekend: day.isWeekend, rainy: day.rainy), fixedStart: fixed,
    type: poi.type == 'restaurant' ? ItemType.meal : ItemType.visit,
  );
  final list = [...day.items];
  list.insert(atIndex ?? list.length, item);
  return withDays(t, [for (var i = 0; i < t.days.length; i++) i == dayIndex ? day.copyWith(items: list) : t.days[i]]);
}

Itinerary applyProposal(Itinerary t, Proposal p) {
  var out = t;
  for (final c in p.changes) {
    out = c.itemId == null ? addPoiToDay(out, p.dayIndex, c.toPoiId) : replaceItemPoi(out, c.itemId!, c.toPoiId);
  }
  return out;
}

// ---------------------------------------------------------------------------------------
// "Nhờ AI sửa": hiểu ý định và gợi ý thay thế
// ---------------------------------------------------------------------------------------

enum AiIntent { cheaper, indoor, lessWalking, similar }

AiIntent parseIntent(String text) {
  final s = text.toLowerCase();
  bool any(List<String> k) => k.any(s.contains);
  if (any(['cheaper', 'cheap', 'rẻ', 'tiết kiệm', 'budget', 'save'])) return AiIntent.cheaper;
  if (any(['indoor', 'rain', 'trong nhà', 'mưa', 'air-con', 'aircon'])) return AiIntent.indoor;
  if (any(['walk', 'đi bộ', 'tired', 'mệt', 'easy', 'dễ'])) return AiIntent.lessWalking;
  return AiIntent.similar;
}

class Alternative {
  const Alternative({required this.poi, required this.costDelta, required this.travelDelta});
  final Poi poi;
  final int costDelta; // âm = rẻ hơn
  final int travelDelta; // phút
}

List<Alternative> alternativesFor(Itinerary t, int dayIndex, String itemId, AiIntent intent) {
  final day = t.days[dayIndex];
  final idx = day.items.indexWhere((i) => i.id == itemId);
  final item = day.items[idx];
  final orig = poiById(item.poiId);
  final prev = idx > 0 ? poiById(day.items[idx - 1].poiId) : null;
  final used = {for (final d in t.days) for (final i in d.items) i.poiId};
  final origCost = costFor(orig, t.adults, t.children).max;

  bool slotOk(Poi p) => _accessible(p, t.stroller) && (item.type == ItemType.meal ? _isFood(p) : (!_isFood(p) && !_nightOnly.contains(p.id) && p.id != 'ba-na'));
  bool intentOk(Poi p) => switch (intent) {
        AiIntent.cheaper => costFor(p, t.adults, t.children).max < origCost,
        AiIntent.indoor => !p.isOutdoor,
        AiIntent.lessWalking => p.accessScore >= 65,
        AiIntent.similar => true,
      };
  if (_nightOnly.contains(orig.id)) {
    // mục buổi tối: chỉ thay bằng điểm buổi tối khác
    final pool = allPois.where((p) => _nightOnly.contains(p.id) && p.id != orig.id).toList();
    return [for (final p in pool) Alternative(poi: p, costDelta: costFor(p, t.adults, t.children).max - origCost, travelDelta: prev == null ? 0 : travelMinutesBetween(prev, p) - (item.travelMinutes ?? 0))];
  }

  List<Poi> pick(bool Function(Poi) filter) => allPois.where((p) => p.id != orig.id && slotOk(p) && filter(p)).toList()
    ..sort((a, b) {
      final ua = used.contains(a.id) ? 1 : 0, ub = used.contains(b.id) ? 1 : 0;
      if (ua != ub) return ua - ub;
      final oa = a.tags.intersection(orig.tags).length, ob = b.tags.intersection(orig.tags).length;
      return ob != oa ? ob - oa : b.rating.compareTo(a.rating);
    });
  var pool = pick(intentOk);
  if (pool.length < 2) pool = [...pool, ...pick((p) => !pool.contains(p) && intent == AiIntent.similar)];
  return [
    for (final p in pool.take(3))
      Alternative(poi: p, costDelta: costFor(p, t.adults, t.children).max - origCost, travelDelta: prev == null ? 0 : travelMinutesBetween(prev, p) - (item.travelMinutes ?? 0)),
  ];
}

// ---------------------------------------------------------------------------------------
// Ngân sách
// ---------------------------------------------------------------------------------------

Map<ExpenseCategory, int> plannedByCategory(Itinerary t) {
  final m = {for (final c in ExpenseCategory.values) c: 0};
  for (final d in t.days) {
    for (final i in d.items) {
      final c = i.type == ItemType.meal ? ExpenseCategory.food : ExpenseCategory.sightseeing;
      m[c] = m[c]! + i.costMax;
    }
  }
  m[ExpenseCategory.transport] = t.transportEst;
  return m;
}

Map<ExpenseCategory, int> spentByCategory(Itinerary t) {
  final m = {for (final c in ExpenseCategory.values) c: 0};
  for (final e in t.expenses) {
    m[e.category] = m[e.category]! + e.amount;
  }
  return m;
}

class Swap {
  const Swap({required this.dayIndex, required this.itemId, required this.to, required this.saving});
  final int dayIndex;
  final String itemId;
  final Poi to;
  final int saving; // VND tiết kiệm
}

/// Đề xuất cân bằng ngân sách: các hoán đổi tiết kiệm nhất (bỏ qua mục đã ghim).
List<Swap> budgetSwaps(Itinerary t, {int limit = 3}) {
  final swaps = <Swap>[];
  for (var d = 0; d < t.days.length; d++) {
    for (final it in t.days[d].items) {
      if (it.isLocked || it.costMax == 0) continue;
      final alts = alternativesFor(t, d, it.id, AiIntent.cheaper).where((a) => a.costDelta < 0);
      if (alts.isEmpty) continue;
      final best = alts.reduce((a, b) => a.costDelta <= b.costDelta ? a : b);
      swaps.add(Swap(dayIndex: d, itemId: it.id, to: best.poi, saving: -best.costDelta));
    }
  }
  swaps.sort((a, b) => b.saving.compareTo(a.saving));
  return swaps.take(limit).toList();
}
