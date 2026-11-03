class Ticket {
  const Ticket({required this.id, required this.poiId, required this.date, required this.slot, required this.adults, required this.children, required this.total, required this.code});
  final String id;
  final String poiId;
  final DateTime date;
  final String slot; // "09:00"
  final int adults;
  final int children;
  final int total; // VND
  final String code; // nội dung mã QR
}

class ClaimedVoucher {
  const ClaimedVoucher({required this.id, required this.poiId, required this.code, required this.expires});
  final String id;
  final String poiId;
  final String code;
  final DateTime expires;
}
