import '../shared/lang.dart';
import '../shared/models/itinerary.dart';

typedef _Json = Map<String, dynamic>;

Map<String, dynamic> tripSnapshot(Itinerary trip) => {
  'title': trip.title, 'budget': trip.budget, 'adults': trip.adults,
  'children': trip.children, 'stroller': trip.stroller,
  'days': [for (final d in trip.days) {
    'date': d.date.toIso8601String().substring(0, 10), 'theme': d.theme, 'rainy': d.rainy,
    'items': [for (final i in d.items) {
      'id': i.id, 'poiId': i.poiId, 'type': i.type.name, 'startMin': i.startMin,
      'durationMin': i.durationMin, 'costMin': i.costMin, 'costMax': i.costMax,
      'reasonEn': i.reason?.en, 'reasonVi': i.reason?.vi, 'travelMinutes': i.travelMinutes,
      'isLocked': i.isLocked, 'fixedStartMin': i.fixedStartMin, 'booked': i.booked,
    }],
  }],
  'expenses': [for (final e in trip.expenses) {
    'id': e.id, 'category': e.category.name, 'amount': e.amount, 'note': e.note,
    'at': e.at.toIso8601String(), 'source': e.source,
  }],
  'proposals': [for (final p in trip.proposals) {
    'id': p.id, 'dayIndex': p.dayIndex, 'trigger': p.trigger, 'title': p.title, 'reason': p.reason,
    'source': p.source, 'status': p.status.name,
    'changes': [for (final c in p.changes) {'itemId': c.itemId, 'toPoiId': c.toPoiId}],
  }],
};

Itinerary tripFromSnapshot(Map<String, dynamic> row) => Itinerary(
  id: row['id'], title: row['title'], budget: row['budget'], adults: row['adults'],
  children: row['children'], stroller: row['stroller'],
  days: [for (final d in (row['days'] as List).cast<_Json>()) ItineraryDay(
    date: DateTime.parse(d['date']), theme: d['theme'], rainy: d['rainy'],
    items: [for (final i in (d['items'] as List).cast<_Json>()) ItineraryItem(
      id: i['id'], poiId: i['poiId'], type: ItemType.values.byName(i['type']),
      startMin: i['startMin'], durationMin: i['durationMin'], costMin: i['costMin'], costMax: i['costMax'],
      reason: i['reasonEn'] == null ? null : LText(i['reasonEn'], i['reasonVi']),
      travelMinutes: i['travelMinutes'], isLocked: i['isLocked'], fixedStartMin: i['fixedStartMin'], booked: i['booked'],
    )],
  )],
  expenses: [for (final e in (row['expenses'] as List).cast<_Json>()) Expense(
    id: e['id'], category: ExpenseCategory.values.byName(e['category']), amount: e['amount'],
    note: e['note'], at: DateTime.parse(e['at']), source: e['source'],
  )],
  proposals: [for (final p in (row['proposals'] as List).cast<_Json>()) Proposal(
    id: p['id'], dayIndex: p['dayIndex'], trigger: p['trigger'], title: p['title'], reason: p['reason'],
    source: p['source'], status: ProposalStatus.values.byName(p['status']),
    changes: [for (final c in (p['changes'] as List).cast<_Json>()) ProposalChange(itemId: c['itemId'], toPoiId: c['toPoiId'])],
  )],
);
