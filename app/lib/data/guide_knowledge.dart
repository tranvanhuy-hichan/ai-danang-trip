import '../shared/lang.dart';

/// Một câu trả lời của hướng dẫn viên ảo: nội dung + nguồn trích dẫn + địa điểm liên quan.
class GuideAnswer {
  const GuideAnswer({required this.text, required this.source, this.poiIds = const []});
  final LText text;
  final String source;
  final List<String> poiIds;
}

class _Entry {
  const _Entry(this.keywords, this.answer);
  final List<String> keywords;
  final GuideAnswer answer;
}

/// Kho tri thức văn hoá MẪU (mô phỏng RAG: chỉ trả lời từ nội dung đã có, kèm nguồn). Khớp backend/db/seed.
const _kb = <_Entry>[
  _Entry(['wear', 'dress', 'clothes', 'pagoda', 'temple', 'linh ung', 'mặc', 'chùa', 'trang phục'], GuideAnswer(
    text: LText(
      'Dress modestly at pagodas: cover your shoulders and knees. Take your shoes off before entering the main hall, keep your voice low, and never point your feet or fingers at Buddha statues.',
      'Khi vào chùa hãy ăn mặc kín đáo: che vai và đầu gối. Cởi giày trước khi vào chính điện, nói nhỏ, và không chỉ chân hay tay vào tượng Phật.'),
    source: 'Culture guide · Etiquette at Linh Ung Pagoda', poiIds: ['linh-ung'])),
  _Entry(['dragon', 'fire', 'water show', 'rồng', 'phun', 'dragon bridge', 'cầu rồng'], GuideAnswer(
    text: LText(
      'The Dragon Bridge is about 666 m long and shaped like a dragon — a symbol of power and luck. On Saturday and Sunday at 21:00 the head breathes fire, then water. Arrive early; roads nearby are restricted during the show.',
      'Cầu Rồng dài khoảng 666 m, hình con rồng — biểu tượng của sức mạnh và may mắn. Tối thứ Bảy và Chủ nhật lúc 21:00 đầu rồng phun lửa rồi phun nước. Nên đến sớm; đường quanh cầu bị hạn chế khi biểu diễn.'),
    source: 'Culture guide · The Dragon Bridge', poiIds: ['dragon-bridge', 'han-river'])),
  _Entry(['mi quang', 'mì quảng', 'noodle', 'pho', 'phở', 'local dish', 'must try', 'món', 'eat'], GuideAnswer(
    text: LText(
      'Mi Quang is the signature noodle dish of Quang region: wide rice noodles with a little rich broth, topped with pork or shrimp, roasted peanuts and a sesame rice cracker. Unlike pho, it is served almost dry — mix it well before eating.',
      'Mì Quảng là món mì đặc sản xứ Quảng: sợi mì gạo bản rộng, ít nước dùng đậm đà, ăn kèm thịt heo hoặc tôm, đậu phộng rang và bánh tráng mè. Khác phở, món này ăn gần như không nước — hãy trộn đều trước khi ăn.'),
    source: 'Culture guide · What is Mi Quang?', poiIds: ['mi-quang', 'han-market'])),
  _Entry(['tip', 'tipping', 'bargain', 'haggle', 'mặc cả', 'boa', 'price', 'market'], GuideAnswer(
    text: LText(
      'Polite bargaining is normal in markets and souvenir shops — smile, and start around 60–70% of the first price. Restaurants and taxis use posted prices or meters. Tipping is not required but appreciated where service is good.',
      'Mặc cả nhã nhặn là bình thường ở chợ và cửa hàng lưu niệm — mỉm cười và trả khoảng 60–70% giá đầu. Nhà hàng và taxi theo giá niêm yết hoặc đồng hồ. Tiền boa không bắt buộc nhưng được hoan nghênh khi phục vụ tốt.'),
    source: 'Culture guide · Bargaining and tipping', poiIds: ['han-market'])),
  _Entry(['rain', 'weather', 'mưa', 'thời tiết', 'indoor', 'trong nhà', 'hot', 'nóng'], GuideAnswer(
    text: LText(
      'On a rainy day, switch to indoor places: the Museum of Cham Sculpture, Han Market and a long lunch of local noodles. If you have a trip, open it and I can swap outdoor stops automatically.',
      'Ngày mưa nên chuyển sang địa điểm trong nhà: Bảo tàng Điêu khắc Chăm, Chợ Hàn và một bữa trưa mì Quảng thong thả. Nếu bạn có chuyến đi, hãy mở nó để tôi tự đổi các điểm ngoài trời.'),
    source: 'Local knowledge base · Weather plans', poiIds: ['cham-museum', 'han-market', 'mi-quang'])),
  _Entry(['hoi an', 'hội an', 'lantern', 'đèn lồng', 'ancient town', 'phố cổ'], GuideAnswer(
    text: LText(
      'Hoi An is about 30 km from Da Nang, a UNESCO World Heritage trading port. Go late afternoon to see the town turn to lantern light; one ticket covers several heritage houses and halls.',
      'Hội An cách Đà Nẵng khoảng 30 km, là thương cảng cổ được UNESCO công nhận. Nên đi cuối chiều để xem phố lên đèn lồng; một vé dùng cho nhiều nhà cổ và hội quán.'),
    source: 'Culture guide · Hoi An', poiIds: ['hoi-an'])),
  _Entry(['ba na', 'bà nà', 'golden bridge', 'cầu vàng', 'cable'], GuideAnswer(
    text: LText(
      'Ba Na Hills is a mountain resort at about 1,400 m. The Golden Bridge is held up by two giant stone hands. Go at opening time to beat queues and bring a light jacket — it is cooler on the hill.',
      'Bà Nà Hills là khu nghỉ trên núi ở độ cao khoảng 1.400 m. Cầu Vàng được nâng bởi đôi bàn tay đá khổng lồ. Hãy đi ngay giờ mở cửa để tránh xếp hàng và mang áo khoác mỏng vì trên núi mát hơn.'),
    source: 'Culture guide · Ba Na Hills', poiIds: ['ba-na'])),
  _Entry(['beach', 'swim', 'biển', 'bơi', 'sunrise', 'bình minh', 'my khe', 'mỹ khê'], GuideAnswer(
    text: LText(
      'My Khe is a long fine-sand beach — calm and cool in the morning, strong sun in the afternoon. Swim only in flagged zones where lifeguards are on duty and bring sunscreen.',
      'Mỹ Khê là bãi biển dài cát mịn — buổi sáng êm và mát, chiều nắng gắt. Chỉ bơi ở khu có cờ và nhân viên cứu hộ, nhớ mang kem chống nắng.'),
    source: 'Culture guide · My Khe Beach', poiIds: ['my-khe'])),
  _Entry(['kid', 'child', 'baby', 'toddler', 'stroller', 'family', 'em bé', 'trẻ', 'xe đẩy', 'gia đình'], GuideAnswer(
    text: LText(
      'With young children, My Khe Beach in the morning and Ba Na Hills (stroller-friendly, with kid chairs) work best. I rate places for families and strollers — tick "Family friendly" in Explore to filter.',
      'Đi cùng trẻ nhỏ, biển Mỹ Khê buổi sáng và Bà Nà Hills (dễ đi xe đẩy, có ghế trẻ em) là hợp nhất. Tôi chấm điểm địa điểm cho gia đình và xe đẩy — chọn "Hợp gia đình" ở Khám phá để lọc.'),
    source: 'Local knowledge base · Family travel', poiIds: ['my-khe', 'ba-na'])),
  _Entry(['budget', 'cost', 'how much', 'cheap', 'chi phí', 'bao nhiêu', 'giá', 'tiền'], GuideAnswer(
    text: LText(
      'A comfortable mid-range day in Da Nang is roughly 1.0–1.5 million ₫ per person including meals, tickets and local transport. Street food keeps it low; Ba Na Hills is the big-ticket day.',
      'Một ngày tầm trung thoải mái ở Đà Nẵng khoảng 1,0–1,5 triệu ₫ mỗi người, gồm ăn uống, vé và đi lại. Ăn đường phố giúp tiết kiệm; Bà Nà là ngày tốn kém nhất.'),
    source: 'Local knowledge base · Budget basics', poiIds: [])),
];

const guideSuggestions = <LText>[
  LText('What should I wear to a pagoda?', 'Đi chùa nên mặc gì?'),
  LText('Why does the Dragon Bridge breathe fire?', 'Vì sao cầu Rồng phun lửa?'),
  LText('What is Mi Quang?', 'Mì Quảng là món gì?'),
  LText('Any tips for rainy days?', 'Ngày mưa nên đi đâu?'),
];

/// Trả lời CHỈ dựa trên kho tri thức; không có thông tin phù hợp thì nói thẳng và gợi ý chủ đề (không bịa).
GuideAnswer answerFor(String question) {
  final q = question.toLowerCase();
  _Entry? best;
  var bestHits = 0;
  for (final e in _kb) {
    final hits = e.keywords.where(q.contains).length;
    if (hits > bestHits) {
      best = e;
      bestHits = hits;
    }
  }
  if (best != null) return best.answer;
  return const GuideAnswer(
    text: LText(
      'I don\'t have reliable information about that yet. I can help with etiquette at pagodas, the Dragon Bridge show, local dishes, bargaining and tipping, Hoi An, Ba Na Hills, the beach, rainy-day plans and travelling with children.',
      'Tôi chưa có thông tin đáng tin về điều đó. Tôi có thể giúp về phép lịch sự ở chùa, màn trình diễn cầu Rồng, món ăn địa phương, mặc cả và tiền boa, Hội An, Bà Nà, biển, kế hoạch ngày mưa và đi cùng trẻ nhỏ.'),
    source: 'Knowledge base (no match)',
  );
}
