import '../lang.dart';

enum ItemType { visit, meal }

class ItineraryItem {
  const ItineraryItem({
    required this.id,
    required this.poiId,
    required this.type,
    required this.startMin,
    required this.durationMin,
    this.costMin = 0,
    this.costMax = 0,
    this.reason,
    this.travelMinutes,
    this.isLocked = false,
    this.fixedStartMin,
    this.booked = false,
  });

  final String id;
  final String poiId;
  final ItemType type;
  final int startMin; // phút từ 00:00
  final int durationMin;
  final int costMin; // VND cho cả nhóm
  final int costMax;
  final LText? reason; // lý do AI chọn
  final int? travelMinutes; // từ điểm trước
  final bool isLocked;
  final int? fixedStartMin; // giờ cố định (vd. xem phun lửa)
  final bool booked;

  int get endMin => startMin + durationMin;

  ItineraryItem copyWith({int? startMin, int? durationMin, int? costMin, int? costMax, LText? reason, int? Function()? travelMinutes, bool? isLocked, bool? booked, String? poiId, int? fixedStartMin}) =>
      ItineraryItem(
        id: id,
        poiId: poiId ?? this.poiId,
        type: type,
        startMin: startMin ?? this.startMin,
        durationMin: durationMin ?? this.durationMin,
        costMin: costMin ?? this.costMin,
        costMax: costMax ?? this.costMax,
        reason: reason ?? this.reason,
        travelMinutes: travelMinutes != null ? travelMinutes() : this.travelMinutes,
        isLocked: isLocked ?? this.isLocked,
        fixedStartMin: fixedStartMin ?? this.fixedStartMin,
        booked: booked ?? this.booked,
      );
}

class ItineraryDay {
  const ItineraryDay({required this.date, required this.theme, required this.items, this.rainy = false});
  final DateTime date;
  final String theme;
  final List<ItineraryItem> items;
  final bool rainy; // thời tiết xấu (giả lập hoặc từ dự báo)

  int get costMax => items.fold(0, (s, i) => s + i.costMax);
  int get costMin => items.fold(0, (s, i) => s + i.costMin);
  bool get isWeekend => date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;

  ItineraryDay copyWith({List<ItineraryItem>? items, bool? rainy, String? theme}) =>
      ItineraryDay(date: date, theme: theme ?? this.theme, items: items ?? this.items, rainy: rainy ?? this.rainy);
}

enum ExpenseCategory { food, sightseeing, transport, lodging, shopping, other }

class Expense {
  const Expense({required this.id, required this.category, required this.amount, required this.note, required this.at, this.source = 'manual'});
  final String id;
  final ExpenseCategory category;
  final int amount;
  final String note;
  final DateTime at;
  final String source; // manual | ocr | booking
}

enum ProposalStatus { pending, accepted, rejected }

/// Một thay đổi AI đề xuất: thay mục `itemId` bằng địa điểm `toPoiId`, hoặc thêm địa điểm mới (itemId == null).
class ProposalChange {
  const ProposalChange({this.itemId, required this.toPoiId});
  final String? itemId;
  final String toPoiId;
}

class Proposal {
  const Proposal({required this.id, required this.dayIndex, required this.trigger, required this.title, required this.reason, required this.source, required this.changes, this.status = ProposalStatus.pending});
  final String id;
  final int dayIndex;
  final String trigger; // weather | event
  final String title;
  final String reason;
  final String source;
  final List<ProposalChange> changes;
  final ProposalStatus status;

  Proposal withStatus(ProposalStatus s) => Proposal(id: id, dayIndex: dayIndex, trigger: trigger, title: title, reason: reason, source: source, changes: changes, status: s);
}

class Itinerary {
  const Itinerary({
    required this.id,
    required this.title,
    required this.days,
    required this.budget,
    required this.adults,
    required this.children,
    this.stroller = false,
    this.expenses = const [],
    this.proposals = const [],
  });

  final String id;
  final String title;
  final List<ItineraryDay> days;
  final int budget;
  final int adults;
  final int children;
  final bool stroller; // có xe đẩy / hạn chế vận động -> ràng buộc cứng về khả năng tiếp cận
  final List<Expense> expenses;
  final List<Proposal> proposals;

  int get people => adults + children;
  /// Chi phí địa điểm/ăn uống dự kiến (cận trên).
  int get plannedMax => days.fold(0, (s, d) => s + d.costMax);

  /// Ước tính di chuyển: ~6.000 ₫/phút (taxi/Grab nội thành).
  int get transportEst => days.fold(0, (s, d) => s + d.items.fold(0, (a, i) => a + (i.travelMinutes ?? 0) * 6000));
  int get spent => expenses.fold(0, (s, e) => s + e.amount);

  /// Tổng dự toán = địa điểm + di chuyển.
  int get totalCostEst => plannedMax + transportEst;
  List<Proposal> get pendingProposals => proposals.where((p) => p.status == ProposalStatus.pending).toList();

  Itinerary copyWith({String? title, List<ItineraryDay>? days, List<Expense>? expenses, List<Proposal>? proposals, int? budget}) => Itinerary(
        id: id,
        title: title ?? this.title,
        days: days ?? this.days,
        budget: budget ?? this.budget,
        adults: adults,
        children: children,
        stroller: stroller,
        expenses: expenses ?? this.expenses,
        proposals: proposals ?? this.proposals,
      );
}

/// Dự báo thời tiết một ngày (mẫu).
class Weather {
  const Weather({required this.summary, required this.summaryVi, required this.tempC, required this.rainChance, required this.rainy});
  final String summary;
  final String summaryVi;
  final int tempC;
  final int rainChance; // %
  final bool rainy;
}
