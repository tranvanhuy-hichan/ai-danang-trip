import '../shared/lang.dart';
import '../shared/models/poi.dart';

/// Dữ liệu địa điểm MẪU (khớp backend/db/seed). Toạ độ, giờ, giá là GẦN ĐÚNG — cần xác minh trước khi dùng thật.
const allPois = <Poi>[
  Poi(
    id: 'dragon-bridge', name: 'Dragon Bridge', nameVi: 'Cầu Rồng', type: 'attraction', area: 'Hải Châu', rating: 4.7, verified: true,
    lat: 16.0610, lng: 108.2276, isOutdoor: true, durationMin: 60, hours: '24h', tags: {'culture', 'nightlife', 'photo'},
    familyScore: 80, accessScore: 75, amenities: ['wc'],
    blurb: LText('Breathes fire and water on Saturday and Sunday nights at 21:00.', 'Phun lửa và nước vào tối thứ Bảy và Chủ nhật lúc 21:00.'),
    story: LText(
      'Opened in 2013, the 666 m bridge is shaped like a dragon, a symbol of power and good luck in Vietnamese culture. On Saturday and Sunday nights the dragon\'s head breathes fire, then water.',
      'Khánh thành năm 2013, cầu dài 666 m có hình con rồng, biểu tượng của sức mạnh và may mắn trong văn hoá Việt. Tối thứ Bảy và Chủ nhật, đầu rồng phun lửa rồi phun nước.'),
    tips: [
      LText('Arrive 30 minutes early to get a spot along the river.', 'Đến sớm 30 phút để chọn chỗ đứng ven sông.'),
      LText('The water show can splash the front rows — keep phones dry.', 'Màn phun nước có thể tạt vào hàng đầu, nhớ che điện thoại.'),
      LText('Roads nearby close to traffic during the show.', 'Đường quanh cầu bị hạn chế xe khi biểu diễn.'),
    ],
    event: LText('Fire & water show · Sat–Sun 21:00', 'Phun lửa & nước · T7–CN 21:00'),
  ),
  Poi(
    id: 'my-khe', name: 'My Khe Beach', nameVi: 'Biển Mỹ Khê', type: 'beach', area: 'Mỹ Khê', rating: 4.6, verified: true,
    lat: 16.0544, lng: 108.2478, isOutdoor: true, durationMin: 150, hours: '24h', tags: {'beach', 'relax', 'nature', 'family'},
    familyScore: 85, accessScore: 60, amenities: ['wc', 'parking', 'kid_chair'],
    blurb: LText('Fine white sand and calm water, great for a morning swim or sunrise.', 'Cát trắng mịn, nước êm, hợp tắm biển buổi sáng hoặc ngắm bình minh.'),
    story: LText('A long fine-sand beach lined with palms. The water is calm in the morning and it is a favourite spot for sunrise swims and beach volleyball.',
        'Bãi biển dài cát mịn, hàng dừa xanh. Buổi sáng nước êm, là nơi quen thuộc để tắm biển lúc bình minh và chơi bóng chuyền bãi biển.'),
    tips: [
      LText('Swim in the morning; the afternoon sun is strong — bring sunscreen.', 'Nên tắm buổi sáng; chiều nắng gắt, nhớ mang kem chống nắng.'),
      LText('Swim only in the flagged zones where lifeguards are on duty.', 'Chỉ bơi ở khu có cờ và nhân viên cứu hộ.'),
    ],
  ),
  Poi(
    id: 'linh-ung', name: 'Linh Ung Pagoda', nameVi: 'Chùa Linh Ứng', type: 'temple', area: 'Sơn Trà', rating: 4.7, verified: true,
    lat: 16.1000, lng: 108.2784, isOutdoor: true, durationMin: 90, hours: '05:00–21:00', tags: {'culture', 'nature', 'photo'},
    familyScore: 70, accessScore: 55, amenities: ['wc', 'parking'],
    blurb: LText('Home of the ~67 m Lady Buddha facing the sea, with views over the whole city.', 'Nơi có tượng Phật Quan Âm cao khoảng 67 m nhìn ra biển, ngắm toàn cảnh thành phố.'),
    story: LText('The pagoda on the Son Tra peninsula is known for the roughly 67 m Lady Buddha statue (Quan Am), a protector of fishermen, facing the sea.',
        'Ngôi chùa trên bán đảo Sơn Trà nổi tiếng với tượng Phật Bà Quan Âm cao khoảng 67 m, che chở ngư dân, hướng ra biển.'),
    tips: [
      LText('Dress modestly: cover shoulders and knees.', 'Ăn mặc kín đáo: che vai và đầu gối.'),
      LText('Take your shoes off before entering the main hall and keep your voice low.', 'Cởi giày trước khi vào chính điện và giữ yên lặng.'),
      LText('Do not point your feet or fingers at Buddha statues.', 'Không chỉ chân hoặc tay vào tượng Phật.'),
    ],
  ),
  Poi(
    id: 'ba-na', name: 'Ba Na Hills & Golden Bridge', nameVi: 'Bà Nà Hills & Cầu Vàng', type: 'attraction', area: 'Hòa Vang', rating: 4.5, priceLevel: 4,
    lat: 15.9977, lng: 107.9886, isOutdoor: true, durationMin: 420, hours: '08:00–17:00', tags: {'nature', 'adventure', 'family', 'photo'},
    familyScore: 90, accessScore: 65, amenities: ['wc', 'parking', 'aircon', 'stroller_ok', 'kid_chair', 'elevator'], sponsored: false,
    ticket: TicketInfo(adult: 1000000, child: 800000, slots: ['08:00', '09:00', '10:00'], capacity: 32),
    blurb: LText('Cable car to a mountain resort, the Golden Bridge held by giant stone hands and a French village.', 'Cáp treo lên khu nghỉ trên núi, Cầu Vàng trong đôi bàn tay đá khổng lồ và làng Pháp.'),
    story: LText('A mountain resort at about 1,400 m reached by record-length cable cars. The Golden Bridge is held up by two giant stone hands.',
        'Khu nghỉ trên núi ở độ cao khoảng 1.400 m, lên bằng tuyến cáp treo dài kỷ lục. Cầu Vàng được nâng bởi đôi bàn tay đá khổng lồ.'),
    tips: [
      LText('Go at opening time to beat the queues.', 'Đi ngay giờ mở cửa để tránh xếp hàng.'),
      LText('It is cooler on the hill — bring a light jacket.', 'Trên núi mát hơn, nên mang áo khoác mỏng.'),
    ],
  ),
  Poi(
    id: 'hoi-an', name: 'Hoi An Ancient Town', nameVi: 'Phố cổ Hội An', type: 'attraction', area: 'Hội An', rating: 4.8, priceLevel: 2, sponsored: true,
    lat: 15.8801, lng: 108.3380, isOutdoor: true, durationMin: 300, hours: '07:00–22:00', tags: {'culture', 'history', 'photo', 'food'},
    familyScore: 75, accessScore: 55, amenities: ['wc', 'parking'],
    ticket: TicketInfo(adult: 120000, child: 0, slots: ['09:00', '14:00', '16:00'], capacity: 60),
    costPerPerson: (80000, 200000),
    blurb: LText('UNESCO World Heritage town of old houses and lantern-lit streets, about 30 km away.', 'Di sản thế giới UNESCO với nhà cổ và phố đèn lồng, cách khoảng 30 km.'),
    story: LText('A well-preserved trading port recognised by UNESCO in 1999. Wooden shophouses, the Japanese Bridge and silk lanterns glowing at dusk.',
        'Thương cảng cổ được bảo tồn tốt, UNESCO công nhận năm 1999. Nhà phố gỗ, Chùa Cầu và những chiếc đèn lồng lụa toả sáng lúc chạng vạng.'),
    tips: [
      LText('Visit late afternoon to see the town turn to lantern light.', 'Đến cuối chiều để xem phố cổ lên đèn lồng.'),
      LText('One ticket covers entry to several heritage houses and halls.', 'Một vé dùng được cho nhiều nhà cổ và hội quán.'),
    ],
  ),
  Poi(
    id: 'marble-mountains', name: 'Marble Mountains', nameVi: 'Ngũ Hành Sơn', type: 'attraction', area: 'Ngũ Hành Sơn', rating: 4.5,
    lat: 16.0033, lng: 108.2636, isOutdoor: true, durationMin: 120, hours: '07:00–17:30', tags: {'nature', 'culture', 'adventure'},
    familyScore: 55, accessScore: 35, amenities: ['wc', 'parking', 'elevator'],
    ticket: TicketInfo(adult: 40000, child: 0, slots: ['07:30', '09:00', '15:00'], capacity: 80),
    blurb: LText('Five limestone hills with caves, pagodas and sea views.', 'Năm ngọn núi đá vôi với hang động, chùa chiền và tầm nhìn ra biển.'),
    story: LText('Five hills named after the five elements — metal, wood, water, fire and earth. Caves hold Buddhist shrines and viewpoints look over the coast.',
        'Năm ngọn núi mang tên ngũ hành: Kim, Mộc, Thuỷ, Hoả, Thổ. Trong hang có các điện thờ Phật và nhiều điểm ngắm bờ biển.'),
    tips: [
      LText('Steps are steep and slippery — wear shoes with grip.', 'Bậc thang dốc và trơn, nên mang giày có độ bám.'),
      LText('An elevator reaches the main viewpoint at Thuy Son.', 'Có thang máy lên điểm ngắm chính ở núi Thuỷ Sơn.'),
    ],
  ),
  Poi(
    id: 'cham-museum', name: 'Museum of Cham Sculpture', nameVi: 'Bảo tàng Điêu khắc Chăm', type: 'museum', area: 'Hải Châu', rating: 4.6,
    lat: 16.0605, lng: 108.2230, isOutdoor: false, durationMin: 90, hours: '07:00–17:00', tags: {'history', 'culture'},
    familyScore: 60, accessScore: 70, amenities: ['wc', 'aircon', 'stroller_ok'],
    ticket: TicketInfo(adult: 60000, child: 0, slots: ['09:00', '14:00'], capacity: 50),
    blurb: LText('A major collection of Cham sculpture, founded in 1915. Indoor and rain-proof.', 'Bộ sưu tập điêu khắc Chăm lớn, thành lập năm 1915. Trong nhà, tránh mưa nắng.'),
    story: LText('Founded in 1915, the museum holds sculptures of the Champa kingdom, roughly from the 7th to the 15th century, reflecting Hindu and Buddhist beliefs.',
        'Thành lập năm 1915, bảo tàng lưu giữ điêu khắc của vương quốc Chăm-pa, khoảng thế kỷ 7 đến 15, phản ánh tín ngưỡng Hindu và Phật giáo.'),
    tips: [LText('Audio guides help — the labels are brief.', 'Nên dùng hướng dẫn âm thanh vì chú thích khá ngắn.')],
  ),
  Poi(
    id: 'han-market', name: 'Han Market', nameVi: 'Chợ Hàn', type: 'market', area: 'Hải Châu', rating: 4.2,
    lat: 16.0689, lng: 108.2243, isOutdoor: false, durationMin: 60, hours: '06:00–19:00', tags: {'shopping', 'food', 'culture'},
    familyScore: 60, accessScore: 50, amenities: ['wc'], costPerPerson: (60000, 150000),
    blurb: LText('Central market for local snacks, textiles and souvenirs.', 'Chợ trung tâm bán đồ ăn vặt, vải vóc và quà lưu niệm.'),
    story: LText('The city\'s central market: dried seafood and snacks on the ground floor, fabrics and tailors above.',
        'Chợ trung tâm thành phố: hải sản khô và đồ ăn vặt ở tầng trệt, vải và tiệm may ở tầng trên.'),
    tips: [LText('Bargain politely with a smile; start around 60–70% of the first price.', 'Mặc cả nhã nhặn, nụ cười; bắt đầu khoảng 60–70% giá đầu tiên.')],
  ),
  Poi(
    id: 'mi-quang', name: 'Ba Mua Mi Quang', nameVi: 'Mì Quảng Bà Mua', type: 'restaurant', area: 'Hải Châu', rating: 4.5, verified: true,
    lat: 16.0687, lng: 108.2147, isOutdoor: false, durationMin: 60, hours: '06:00–21:00', tags: {'food'},
    familyScore: 65, accessScore: 60, amenities: ['wc', 'aircon', 'kid_chair'], costPerPerson: (40000, 80000),
    voucher: VoucherInfo(
      title: LText('15% off your lunch', 'Giảm 15% bữa trưa'), code: 'MIQUANG15',
      description: LText('Valid 10:00–14:00 for groups up to 6.', 'Áp dụng 10:00–14:00 cho nhóm tối đa 6 người.')),
    blurb: LText('The signature noodle dish of Quang region, served almost dry.', 'Món mì đặc sản xứ Quảng, ăn gần như không nước.'),
    story: LText('Mi Quang is wide rice noodles with a small amount of rich broth, topped with pork or shrimp, roasted peanuts and a sesame rice cracker. Unlike pho, it is served almost dry.',
        'Mì Quảng là sợi mì gạo bản rộng với ít nước dùng đậm đà, ăn kèm thịt heo hoặc tôm, đậu phộng rang và bánh tráng mè. Khác phở, món này ăn gần như không nước.'),
    tips: [LText('Mix everything well before eating and add herbs and chilli to taste.', 'Trộn đều trước khi ăn, thêm rau và ớt tuỳ khẩu vị.')],
  ),
  Poi(
    id: 'han-river', name: 'Han River Night Walk', nameVi: 'Dạo sông Hàn về đêm', type: 'attraction', area: 'Hải Châu', rating: 4.6,
    lat: 16.0720, lng: 108.2250, isOutdoor: true, durationMin: 90, hours: '17:00–23:00', tags: {'nightlife', 'photo', 'relax'},
    familyScore: 75, accessScore: 80, amenities: ['wc'], costPerPerson: (0, 100000),
    blurb: LText('Riverside promenade with views of the lit-up bridges.', 'Con đường ven sông ngắm những cây cầu lên đèn.'),
    story: LText('The riverside promenade connects several bridges that light up after dark — a relaxed walk with cafés and street snacks.',
        'Con đường ven sông nối nhiều cây cầu lên đèn về đêm, dạo bộ thư thả với quán cà phê và đồ ăn vặt.'),
    tips: [LText('Sunset around 17:30 gives the best light for photos.', 'Hoàng hôn khoảng 17:30 cho ánh sáng đẹp nhất để chụp ảnh.')],
  ),
];

final _byId = {for (final p in allPois) p.id: p};
final _extra = <String, Poi>{}; // địa điểm do đối tác đăng ký và đã được duyệt

final _catalog = <String, Poi>{};

void registerCatalogPoi(Poi poi) => _catalog[poi.id] = poi;

Poi poiById(String id) => poiOrNull(id)!;
Poi? catalogPoiOrNull(String id) => _catalog[id];

Poi? poiOrNull(String id) => catalogPoiOrNull(id) ?? _byId[id] ?? _extra[id];

void registerExtraPoi(Poi p) => _extra[p.id] = p;
void unregisterExtraPoi(String id) => _extra.remove(id);
List<Poi> get extraPois => _extra.values.toList();
