import '../shared/models/trip_request.dart';

/// Kết quả phân tích câu mô tả chuyến đi. [found] = các trường đã nhận diện được (để giao diện tô sáng).
class ParsedTrip {
  const ParsedTrip(this.request, this.found);
  final TripRequest request;
  final Set<String> found; // adults, children, budget, days, interests, pace, stroller

  bool get isEmpty => found.isEmpty;
}

const _interestWords = <String, List<String>>{
  'food': ['food', 'eat', 'seafood', 'ẩm thực', 'hải sản', 'ăn ', 'đồ ăn', 'foodie'],
  'beach': ['beach', 'sea', 'swim', 'biển', 'bơi'],
  'culture': ['culture', 'cultural', 'văn hóa', 'văn hoá', 'pagoda', 'chùa', 'temple'],
  'history': ['history', 'historic', 'lịch sử', 'museum', 'bảo tàng'],
  'nature': ['nature', 'mountain', 'hiking', 'thiên nhiên', 'núi'],
  'nightlife': ['nightlife', 'night', 'về đêm', 'bar', 'party'],
  'shopping': ['shopping', 'shop', 'mua sắm', 'market', 'chợ'],
  'relax': ['relax', 'spa', 'resort', 'nghỉ dưỡng', 'thư giãn', 'chill'],
  'adventure': ['adventure', 'khám phá', 'explore', 'trek'],
  'photo': ['photo', 'check-in', 'check in', 'chụp ảnh', 'sống ảo'],
};

int? _int(Match? m, [int g = 1]) => m == null ? null : int.tryParse(m.group(g)!);

/// Hiểu một câu mô tả tự nhiên (tiếng Việt/Anh) và trích xuất yêu cầu chuyến đi.
/// Đây là bản MÔ PHỎNG cho skill `S-parse-request` của Orchestrator Agent (LLM) — dùng luật đơn giản, chạy offline.
ParsedTrip parseTripText(String input, {TripRequest? base, DateTime? now}) {
  final text = ' ${input.toLowerCase().replaceAll('\n', ' ')} ';
  final found = <String>{};
  var r = base ?? const TripRequest();

  // --- Ngân sách ---
  int? budget;
  final mil = RegExp(r'(\d+(?:[.,]\d+)?)\s*(?:m\b|tr\b|triệu|million|mil\b)').firstMatch(text);
  if (mil != null) {
    budget = (double.parse(mil.group(1)!.replaceAll(',', '.')) * 1000000).round();
  } else {
    final big = RegExp(r'(\d{1,3}(?:[.,]\d{3}){2,})').firstMatch(text);
    if (big != null) budget = int.tryParse(big.group(1)!.replaceAll(RegExp(r'[.,]'), ''));
  }
  if (budget != null && budget >= 500000) {
    r = r.copyWith(budgetTotal: budget);
    found.add('budget');
  }

  // --- Số ngày ---
  final days = _int(RegExp(r'(\d+)\s*(?:days?|ngày|nights?|đêm)').firstMatch(text));
  if (days != null && days >= 1 && days <= 30) {
    final start = (r.startDate != null && r.hasDates) ? r.startDate! : (now ?? DateTime.now()).add(const Duration(days: 14));
    r = r.copyWith(startDate: start, endDate: start.add(Duration(days: days - 1)));
    found.add('days');
  }

  // --- Người lớn / trẻ em ---
  var adults = _int(RegExp(r'(\d+)\s*(?:adults?|người lớn|ng lớn)').firstMatch(text));
  if (adults == null) {
    if (RegExp(r'couple|cặp đôi|vợ chồng|honeymoon|2 người|two of us').hasMatch(text)) {
      adults = 2;
    } else if (RegExp(r'\bsolo\b|một mình|by myself').hasMatch(text)) {
      adults = 1;
    }
  }
  if (adults != null && adults >= 1 && adults <= 20) {
    r = r.copyWith(adults: adults);
    found.add('adults');
  }

  final childWord = RegExp(r'kids?|children|child|toddlers?|babies|baby|\bbé\b|trẻ em|em bé|trẻ nhỏ');
  var children = _int(RegExp(r'(\d+)\s*(?:kids?|children|child|toddlers?|babies|baby|bé|trẻ em|em bé|trẻ nhỏ)').firstMatch(text));
  final ages = [for (final m in RegExp(r'(\d{1,2})\s*(?:years? old|yo\b|y/o|tuổi)').allMatches(text)) int.parse(m.group(1)!)].where((a) => a <= 17).toList();
  final hasChildWord = childWord.hasMatch(text);
  if (children == null && hasChildWord) children = ages.isNotEmpty ? ages.length : 1;
  if (children != null && children >= 1 && children <= 10) {
    final isToddler = RegExp(r'toddler|baby|babies|em bé|\bbé\b|trẻ nhỏ').hasMatch(text);
    final list = <int>[for (var i = 0; i < children; i++) i < ages.length ? ages[i] : (isToddler ? 2 : 8)];
    r = r.copyWith(childrenAges: list);
    found.add('children');
  }

  // --- Xe đẩy / hạn chế đi bộ / nhịp độ ---
  if (RegExp(r'stroller|xe đẩy|pram').hasMatch(text)) {
    r = r.copyWith(stroller: true);
    found.add('stroller');
  }
  if (RegExp(r'relax|slow|chill|thư thả|nhẹ nhàng|ít đi bộ|không đi bộ nhiều|avoid.{0,12}walk|no long walk|less walking').hasMatch(text)) {
    r = r.copyWith(pace: Pace.relaxed);
    found.add('pace');
  } else if (RegExp(r'packed|busy|dày đặc|nhiều điểm|see everything|as much as').hasMatch(text)) {
    r = r.copyWith(pace: Pace.busy);
    found.add('pace');
  }

  // --- Sở thích ---
  final interests = <String>{
    for (final e in _interestWords.entries)
      if (e.value.any(text.contains)) e.key,
  };
  if (interests.isNotEmpty) {
    r = r.copyWith(interests: interests);
    found.add('interests');
  }

  return ParsedTrip(r, found);
}
