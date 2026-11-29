import 'dart:convert';

import 'package:danangtrip_app/data/trip_sync.dart';
import 'package:danangtrip_app/shared/lang.dart';
import 'package:danangtrip_app/shared/models/itinerary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('trip snapshot preserves edits, expenses and proposals after reload', () {
    final trip = Itinerary(
      id: 'test-trip',
      title: 'Đà Nẵng',
      adults: 2,
      children: 1,
      stroller: true,
      budget: 2000000,
      days: [
        ItineraryDay(
          date: DateTime(2026, 12, 5),
          theme: 'Hải Châu',
          rainy: true,
          items: const [
            ItineraryItem(
              id: 'visit-1', poiId: 'dragon-bridge', type: ItemType.visit,
              startMin: 1260, durationMin: 30, costMin: 0, costMax: 10000,
              reason: LText('River view', 'Ngắm sông'), travelMinutes: 10,
              fixedStartMin: 1260, isLocked: true, booked: true,
            ),
          ],
        ),
      ],
      expenses: [
        Expense(id: 'expense-1', category: ExpenseCategory.food,
            amount: 60000, note: 'Mì Quảng', at: DateTime(2026, 12, 5, 12)),
      ],
      proposals: const [
        Proposal(id: 'proposal-1', dayIndex: 0, trigger: 'weather', title: 'Đổi điểm',
            reason: 'Mưa', source: 'demo', status: ProposalStatus.rejected,
            changes: [ProposalChange(itemId: 'visit-1', toPoiId: 'cham-museum')]),
      ],
    );

    final restored = tripFromSnapshot(
      jsonDecode(jsonEncode({'id': trip.id, ...tripSnapshot(trip)}))
          as Map<String, dynamic>,
    );
    expect(restored.id, trip.id);
    expect(restored.spent, 60000);
    expect(restored.days.single.items.single.isLocked, isTrue);
    expect(restored.proposals.single.status, ProposalStatus.rejected);
    expect(tripSnapshot(restored), equals(tripSnapshot(trip)));
  });
}
