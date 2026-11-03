enum Pace { relaxed, normal, busy }

/// Cùng cấu trúc với `TripRequest` ở docs/architecture/04-api-spec.md.
class TripRequest {
  const TripRequest({
    this.adults = 2,
    this.childrenAges = const [],
    this.stroller = false,
    this.startDate,
    this.endDate,
    this.budgetTotal = 15000000,
    this.interests = const {'food', 'beach'},
    this.pace = Pace.normal,
  });

  final int adults;
  final List<int> childrenAges;
  final bool stroller;
  final DateTime? startDate;
  final DateTime? endDate;
  final int budgetTotal; // VND
  final Set<String> interests;
  final Pace pace;

  int get children => childrenAges.length;
  bool get hasToddler => childrenAges.any((a) => a < 6);

  int get numDays {
    if (startDate == null || endDate == null) return 0;
    return endDate!.difference(startDate!).inDays + 1;
  }

  bool get hasDates => numDays > 0;

  TripRequest copyWith({
    int? adults,
    List<int>? childrenAges,
    bool? stroller,
    DateTime? startDate,
    DateTime? endDate,
    int? budgetTotal,
    Set<String>? interests,
    Pace? pace,
  }) =>
      TripRequest(
        adults: adults ?? this.adults,
        childrenAges: childrenAges ?? this.childrenAges,
        stroller: stroller ?? this.stroller,
        startDate: startDate ?? this.startDate,
        endDate: endDate ?? this.endDate,
        budgetTotal: budgetTotal ?? this.budgetTotal,
        interests: interests ?? this.interests,
        pace: pace ?? this.pace,
      );

  Map<String, dynamic> toJson() => {
        'destination': 'danang',
        'start_date': startDate?.toIso8601String().substring(0, 10),
        'end_date': endDate?.toIso8601String().substring(0, 10),
        'adults': adults,
        'children': [for (final a in childrenAges) {'age': a}],
        'budget_total': budgetTotal,
        'currency': 'VND',
        'interests': {for (final i in interests) i: 4},
        'pace': pace.name,
        'has_toddler': hasToddler,
        'stroller': stroller,
      };
}
