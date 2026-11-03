import 'package:danangtrip_app/data/guide_knowledge.dart';
import 'package:danangtrip_app/data/nl_parser.dart';
import 'package:danangtrip_app/data/pois.dart';
import 'package:danangtrip_app/data/trip_engine.dart';
import 'package:danangtrip_app/shared/models/itinerary.dart';
import 'package:danangtrip_app/shared/models/trip_request.dart';
import 'package:flutter_test/flutter_test.dart';

TripRequest req({int days = 3, int adults = 2, List<int> kids = const [], Set<String> interests = const {'food', 'beach'}, int budget = 15000000, DateTime? start, bool stroller = false}) {
  final s = start ?? DateTime(2026, 12, 7); // thứ Hai
  return TripRequest(adults: adults, childrenAges: kids, interests: interests, budgetTotal: budget, startDate: s, endDate: s.add(Duration(days: days - 1)), stroller: stroller);
}

void main() {
  group('sinh lịch trình', () {
    test('đúng số ngày, mỗi ngày có điểm, id duy nhất', () {
      final t = generateItinerary(req(days: 4), id: 't');
      expect(t.days.length, 4);
      expect(t.days.every((d) => d.items.length >= 2), isTrue);
      final ids = [for (final d in t.days) ...d.items.map((i) => i.id)];
      expect(ids.toSet().length, ids.length);
    });

    test('chỉ dùng địa điểm có trong dữ liệu (không bịa)', () {
      final t = generateItinerary(req(days: 5, interests: {'culture', 'nature'}), id: 't');
      for (final d in t.days) {
        for (final i in d.items) {
          expect(poiOrNull(i.poiId), isNotNull, reason: i.poiId);
        }
      }
    });

    test('giờ trong ngày tăng dần, không chồng lấn', () {
      final t = generateItinerary(req(days: 5), id: 't');
      for (final d in t.days) {
        for (var i = 1; i < d.items.length; i++) {
          expect(d.items[i].startMin, greaterThanOrEqualTo(d.items[i - 1].endMin), reason: 'ngày ${d.date}');
        }
      }
    });

    test('sở thích ẩm thực + biển -> có quán ăn và bãi biển', () {
      final t = generateItinerary(req(days: 3, interests: {'food', 'beach'}), id: 't');
      final all = {for (final d in t.days) for (final i in d.items) i.poiId};
      expect(all.contains('my-khe'), isTrue);
      expect(t.days.every((d) => d.items.any((i) => i.type == ItemType.meal)), isTrue);
    });

    test('cuối tuần có cầu Rồng (phun lửa T7/CN) cố định 20:30', () {
      // 5/12/2026 là thứ Bảy
      final t = generateItinerary(req(days: 2, start: DateTime(2026, 12, 5)), id: 't');
      final sat = t.days.first;
      expect(sat.isWeekend, isTrue);
      final dragon = sat.items.where((i) => i.poiId == 'dragon-bridge');
      expect(dragon, isNotEmpty);
      expect(dragon.first.fixedStartMin, 20 * 60 + 30);
      expect(eventFor(poiById('dragon-bridge'), sat.date), isNotNull);
      expect(eventFor(poiById('dragon-bridge'), DateTime(2026, 12, 7)), isNull); // thứ Hai: không có
    });

    test('đi cùng trẻ nhỏ + xe đẩy -> tránh Ngũ Hành Sơn (nhiều bậc thang)', () {
      final t = generateItinerary(req(days: 3, adults: 2, kids: [2], stroller: true, interests: {'nature', 'culture'}), id: 't');
      final all = {for (final d in t.days) for (final i in d.items) i.poiId};
      expect(all.contains('marble-mountains'), isFalse);
    });

    test('chi phí tính theo nhóm: trẻ em được giá vé trẻ em', () {
      final adultsOnly = costFor(poiById('ba-na'), 2, 0);
      final withKid = costFor(poiById('ba-na'), 2, 1);
      expect(adultsOnly.max, 2000000);
      expect(withKid.max, 2800000); // 2×1.000.000 + 1×800.000
    });

    test('đi 3+ ngày với trẻ nhỏ -> có ngày Bà Nà', () {
      final t = generateItinerary(req(days: 3, adults: 2, kids: [5], interests: {'nature', 'family'}), id: 't');
      expect(t.days.any((d) => d.items.any((i) => i.poiId == 'ba-na')), isTrue);
    });
  });

  group('tính lại giờ & kiểm tra', () {
    test('đổi thứ tự -> giờ và thời gian di chuyển được tính lại', () {
      final t = generateItinerary(req(days: 1), id: 't');
      final items = t.days.first.items;
      final reordered = recalcItems([items[1], items[0], ...items.skip(2)]);
      expect(reordered.first.travelMinutes, isNull);
      for (var i = 1; i < reordered.length; i++) {
        expect(reordered[i].startMin, greaterThanOrEqualTo(reordered[i - 1].endMin));
        expect(reordered[i].travelMinutes, isNotNull);
      }
    });

    test('cảnh báo khi vượt giờ đóng cửa', () {
      final it = makeItem(id: 'x', poi: poiById('cham-museum'), startMin: 16 * 60, adults: 2, children: 0); // 16:00 + 90' > 17:00
      expect(warningsFor(it), contains(Warning.closedAfter));
      final ok = makeItem(id: 'y', poi: poiById('cham-museum'), startMin: 9 * 60, adults: 2, children: 0);
      expect(warningsFor(ok), isEmpty);
    });

    test('thời gian di chuyển hợp lý: Hội An xa hơn Hải Châu nhiều', () {
      final near = travelMinutesBetween(poiById('han-market'), poiById('cham-museum'));
      final far = travelMinutesBetween(poiById('han-market'), poiById('hoi-an'));
      expect(near, lessThan(15));
      expect(far, greaterThan(near * 2));
    });
  });

  group('thích ứng thời tiết & sự kiện', () {
    test('mưa lớn -> đề xuất thay điểm ngoài trời bằng điểm trong nhà; chấp nhận thì lịch đổi', () {
      var t = generateItinerary(req(days: 3, interests: {'beach', 'food'}), id: 't');
      // chọn ngày có điểm ngoài trời
      final day = t.days.indexWhere((d) => d.items.any((i) => poiById(i.poiId).isOutdoor));
      t = t.copyWith(days: [for (var i = 0; i < t.days.length; i++) i == day ? t.days[i].copyWith(rainy: true) : t.days[i]]);
      final p = buildRainProposal(t, day)!;
      expect(p.trigger, 'weather');
      expect(p.changes, isNotEmpty);
      for (final c in p.changes) {
        expect(poiById(c.toPoiId).isOutdoor, isFalse);
      }
      final after = applyProposal(t, p);
      expect(after.days[day].items.where((i) => poiById(i.poiId).isOutdoor && !i.isLocked && i.type == ItemType.visit).length,
          lessThan(t.days[day].items.where((i) => poiById(i.poiId).isOutdoor).length));
    });

    test('mục đã ghim không bị đổi khi mưa', () {
      var t = generateItinerary(req(days: 1), id: 't');
      final locked = t.days.first.items.map((i) => poiById(i.poiId).isOutdoor ? i.copyWith(isLocked: true) : i).toList();
      t = t.copyWith(days: [t.days.first.copyWith(items: locked)]);
      expect(buildRainProposal(t, 0), isNull);
    });

    test('dự báo: ngày mưa cho xác suất cao', () {
      final t = generateItinerary(req(days: 1), id: 't');
      expect(weatherFor(t.days.first).rainy, isFalse);
      expect(weatherFor(t.days.first.copyWith(rainy: true)).rainChance, greaterThanOrEqualTo(80));
    });
  });

  group('nhờ AI sửa', () {
    test('hiểu ý định từ câu lệnh (VI/EN)', () {
      expect(parseIntent('Replace with a cheaper place'), AiIntent.cheaper);
      expect(parseIntent('chọn chỗ nào rẻ hơn'), AiIntent.cheaper);
      expect(parseIntent('it is raining, indoor please'), AiIntent.indoor);
      expect(parseIntent('ít đi bộ thôi'), AiIntent.lessWalking);
      expect(parseIntent('something like this'), AiIntent.similar);
    });

    test('gợi ý rẻ hơn thật sự rẻ hơn và cùng loại (ăn uống vẫn là ăn uống)', () {
      final t = generateItinerary(req(days: 3, interests: {'food'}), id: 't');
      for (var d = 0; d < t.days.length; d++) {
        for (final it in t.days[d].items.where((i) => i.type == ItemType.meal)) {
          final alts = alternativesFor(t, d, it.id, AiIntent.cheaper);
          for (final a in alts) {
            expect(a.costDelta, lessThan(0));
            expect(a.poi.type == 'restaurant' || a.poi.type == 'market', isTrue);
          }
        }
      }
    });

    test('thêm địa điểm vào ngày và hoàn tác qua danh sách', () {
      final t = generateItinerary(req(days: 1), id: 't');
      final n = t.days.first.items.length;
      final t2 = addPoiToDay(t, 0, 'cham-museum');
      expect(t2.days.first.items.length, n + 1);
      expect(t2.days.first.items.last.poiId, 'cham-museum');
    });
  });

  group('ngân sách', () {
    test('phân loại chi phí dự kiến khớp tổng', () {
      final t = generateItinerary(req(days: 3), id: 't');
      final planned = plannedByCategory(t);
      expect(planned.values.fold(0, (a, b) => a + b), t.totalCostEst);
      expect(planned[ExpenseCategory.food]! > 0, isTrue);
    });

    test('đề xuất cân bằng ngân sách: mỗi hoán đổi đều tiết kiệm', () {
      final t = generateItinerary(req(days: 4, interests: {'nature', 'family'}, kids: [5]), id: 't');
      for (final s in budgetSwaps(t)) {
        expect(s.saving, greaterThan(0));
      }
    });
  });

  group('hiểu yêu cầu bằng lời', () {
    test('tiếng Anh đầy đủ', () {
      final p = parseTripText('2 adults + 1 toddler, 4 days, 15M VND, love seafood and beaches, avoid long walks', now: DateTime(2026, 12, 1));
      expect(p.request.adults, 2);
      expect(p.request.childrenAges, [2]);
      expect(p.request.numDays, 4);
      expect(p.request.budgetTotal, 15000000);
      expect(p.request.interests, containsAll(['food', 'beach']));
      expect(p.request.pace, Pace.relaxed);
      expect(p.found, containsAll(['adults', 'children', 'days', 'budget', 'interests', 'pace']));
    });

    test('tiếng Việt', () {
      final p = parseTripText('Gia đình 2 người lớn, 1 bé 3 tuổi, đi 3 ngày, ngân sách 20 triệu, thích hải sản và biển');
      expect(p.request.adults, 2);
      expect(p.request.childrenAges, [3]);
      expect(p.request.numDays, 3);
      expect(p.request.budgetTotal, 20000000);
      expect(p.request.interests, containsAll(['food', 'beach']));
    });

    test('số tiền dạng 15.000.000 và cặp đôi', () {
      final p = parseTripText('cặp đôi, 2 ngày, 15.000.000đ, thích văn hóa');
      expect(p.request.adults, 2);
      expect(p.request.budgetTotal, 15000000);
      expect(p.request.interests, contains('culture'));
    });

    test('câu không liên quan -> không nhận diện gì (không đoán)', () {
      expect(parseTripText('hello there, how are you').isEmpty, isTrue);
    });
  });

  group('hướng dẫn viên ảo (chỉ trả lời từ kho tri thức)', () {
    test('trả lời đúng chủ đề, có nguồn', () {
      final a = answerFor('What should I wear to the pagoda?');
      expect(a.text.en, contains('shoulders'));
      expect(a.source, isNotEmpty);
      expect(a.poiIds, contains('linh-ung'));
      expect(answerFor('Mì Quảng là gì').poiIds, contains('mi-quang'));
    });

    test('câu hỏi ngoài kiến thức -> nói không biết thay vì bịa', () {
      final a = answerFor('Who won the football world cup in 2018?');
      expect(a.source, contains('no match'));
      expect(a.text.en, contains("don't have reliable information"));
    });
  });
}
