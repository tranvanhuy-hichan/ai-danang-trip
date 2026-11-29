import '../lang.dart';

class TicketInfo {
  const TicketInfo({required this.adult, required this.child, this.slots = const ['09:00', '11:00', '14:00'], this.capacity = 40});
  final int adult; // VND
  final int child;
  final List<String> slots;
  final int capacity; // chỗ còn lại mẫu mỗi khung giờ
}

class VoucherInfo {
  const VoucherInfo({required this.title, required this.code, required this.description});
  final LText title;
  final String code;
  final LText description;
}

class Poi {
  const Poi({
    required this.id,
    required this.name,
    required this.nameVi,
    required this.type,
    required this.area,
    required this.blurb,
    required this.lat,
    required this.lng,
    required this.rating,
    this.priceLevel = 1,
    this.verified = false,
    this.sponsored = false,
    this.isOutdoor = true,
    this.durationMin = 60,
    this.hours = '07:00–17:00',
    this.weeklyHours,
    this.tags = const {},
    this.familyScore = 70,
    this.accessScore = 60,
    this.amenities = const [],
    this.story,
    this.tips = const [],
    this.costPerPerson = const (0, 0),
    this.ticket,
    this.voucher,
    this.event,
    this.photo,
  });

  final String id;
  final String name;
  final String nameVi;
  final String type; // restaurant, attraction, beach, temple, museum, market
  final String area;
  final LText blurb;
  final double lat;
  final double lng;
  final double rating;
  final int priceLevel; // 1..4
  final bool verified;
  final bool sponsored;
  final bool isOutdoor;
  final int durationMin;
  final Map<int, (String, String)>? weeklyHours;
  final String hours; // "07:00–17:00" hoặc "24h"
  final Set<String> tags; // food, beach, culture, history, nature, nightlife, shopping, relax, adventure, family
  final int familyScore; // 0..100
  final int accessScore; // 0..100 (xe đẩy/người hạn chế vận động)
  final List<String> amenities; // wc, parking, aircon, kid_chair, stroller_ok, wheelchair, elevator, wifi
  final LText? story;
  final List<LText> tips;
  final (int, int) costPerPerson; // khoảng giá ăn uống/chi tiêu mỗi người (khi không có vé)
  final TicketInfo? ticket;
  final VoucherInfo? voucher;
  final LText? event; // sự kiện định kỳ gắn với địa điểm
  final String? photo; // ảnh riêng (địa điểm của đối tác); mặc định theo id

  bool get bookable => ticket != null && ticket!.adult > 0 && (type == 'attraction');

  /// Ảnh xem thử trong assets (id trùng tên file). Sau này lấy từ `poi_media`.
  String get image => photo ?? 'assets/images/$id.jpg';

  String nameFor(String lang) => lang == 'vi' ? nameVi : name;

  static int minutes(String hhmm) {
    final p = hhmm.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  /// Giờ mở/đóng cửa (phút từ 0h); null nếu mở 24h.
  int? get openMinutes => hours.isEmpty || hours == '24h' ? null : minutes(hours.split('–').first);
  int? get closeMinutes => hours.isEmpty || hours == '24h' ? null : minutes(hours.split('–').last);

  bool get isFree => ticket == null && costPerPerson.$2 == 0;
}
