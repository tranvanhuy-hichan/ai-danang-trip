import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shared/lang.dart';
import '../shared/models/poi.dart';
import 'pois.dart';

enum PlaceStatus { draft, pending, approved, rejected }

/// Địa điểm do đối tác đăng ký (F09). Luồng: gửi duyệt → admin duyệt → hiển thị cho du khách.
class MerchantPlace {
  const MerchantPlace({
    required this.id,
    required this.name,
    required this.type,
    required this.address,
    required this.description,
    required this.photo,
    this.open = '08:00',
    this.close = '22:00',
    this.priceLevel = 2,
    this.amenities = const {},
    this.status = PlaceStatus.pending,
    this.views = 0,
    this.saves = 0,
    this.adds = 0,
  });

  final String id;
  final String name;
  final String type; // restaurant | cafe | attraction | craft_village
  final String address;
  final String description;
  final String photo; // asset
  final String open;
  final String close;
  final int priceLevel;
  final Set<String> amenities;
  final PlaceStatus status;
  final int views;
  final int saves;
  final int adds;

  MerchantPlace withStatus(PlaceStatus s) => MerchantPlace(
        id: id, name: name, type: type, address: address, description: description, photo: photo, open: open, close: close,
        priceLevel: priceLevel, amenities: amenities, status: s, views: views, saves: saves, adds: adds,
      );

  /// Cách địa điểm hiển thị cho du khách khi đã được duyệt.
  Poi toPoi() {
    final h = id.hashCode.abs();
    return Poi(
      id: 'm-$id',
      name: name,
      nameVi: name,
      type: type,
      area: address,
      blurb: LText(description),
      lat: 16.0544 + ((h % 200) - 100) / 4000,
      lng: 108.2200 + (((h ~/ 200) % 200) - 100) / 4000,
      rating: 0,
      priceLevel: priceLevel,
      verified: true,
      isOutdoor: false,
      durationMin: 60,
      hours: '$open–$close',
      tags: switch (type) {
        'restaurant' => {'food'},
        'cafe' => {'food', 'relax'},
        'craft_village' => {'culture', 'shopping'},
        _ => {'culture'},
      },
      familyScore: amenities.contains('kid_chair') ? 85 : 60,
      accessScore: amenities.contains('wheelchair') || amenities.contains('stroller_ok') ? 80 : 55,
      amenities: amenities.toList(),
      costPerPerson: (priceLevel * 40000, priceLevel * 120000),
      photo: photo,
    );
  }
}

class MerchantPlacesController extends Notifier<List<MerchantPlace>> {
  @override
  List<MerchantPlace> build() {
    final seed = [
      const MerchantPlace(
        id: 's1', name: 'Hải Sản Bé Mặn', type: 'restaurant', address: 'Mỹ Khê', priceLevel: 3, photo: 'assets/images/mi-quang.jpg',
        description: 'Fresh seafood by My Khe beach. Kid chairs and air-conditioning.', amenities: {'kid_chair', 'aircon', 'parking'},
        status: PlaceStatus.approved, views: 1240, saves: 186, adds: 74,
      ),
      const MerchantPlace(
        id: 's2', name: 'Cà phê Cộng – Bạch Đằng', type: 'cafe', address: 'Hải Châu', priceLevel: 1, photo: 'assets/images/han-market.jpg',
        description: 'Retro-style cafe by the Han River, known for coconut coffee.', amenities: {'aircon', 'wifi'}, status: PlaceStatus.pending,
      ),
    ];
    for (final p in seed.where((p) => p.status == PlaceStatus.approved)) {
      registerExtraPoi(p.toPoi());
    }
    return seed;
  }

  void submit(MerchantPlace p) => state = [p, ...state];

  /// Mô phỏng quyết định của Admin (thật: Admin Portal `/admin/pois/{id}:approve`).
  void approve(String id) {
    state = [
      for (final p in state)
        if (p.id == id)
          () {
            final approved = p.withStatus(PlaceStatus.approved);
            registerExtraPoi(approved.toPoi());
            return approved;
          }()
        else
          p,
    ];
  }

  void remove(String id) {
    unregisterExtraPoi('m-$id');
    state = state.where((p) => p.id != id).toList();
  }
}

final merchantPlacesProvider = NotifierProvider<MerchantPlacesController, List<MerchantPlace>>(MerchantPlacesController.new);
