import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../data/nl_parser.dart';
import '../../data/repositories.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/format.dart';
import '../../shared/lang.dart';
import '../../shared/models/trip_request.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/photo.dart';

const _totalSteps = 3; // ai đi -> thời gian & ngân sách -> xác nhận

/// Wizard nhập nhu cầu chuyến đi (F01). Chưa có ô "mô tả bằng lời" (cần agent `S-parse-request`).
class TripWizardScreen extends ConsumerStatefulWidget {
  const TripWizardScreen({super.key});

  @override
  ConsumerState<TripWizardScreen> createState() => _TripWizardScreenState();
}

class _TripWizardScreenState extends ConsumerState<TripWizardScreen> {
  int _step = 0;
  bool _generating = false;
  late TripRequest _req;
  final _budget = TextEditingController();
  final _nl = TextEditingController();
  Set<String> _understood = {};
  bool _nlTried = false;

  @override
  void initState() {
    super.initState();
    final start = DateTime.now().add(const Duration(days: 14));
    _req = TripRequest(startDate: start, endDate: start.add(const Duration(days: 2)));
    _budget.text = _req.budgetTotal.toString();
  }

  @override
  void dispose() {
    _nl.dispose();
    _budget.dispose();
    super.dispose();
  }

  void _update(TripRequest r) => setState(() => _req = r);

  /// Hiểu câu mô tả tự nhiên và điền sẵn các bước bên dưới (mô phỏng skill S-parse-request).
  void _understand() {
    FocusScope.of(context).unfocus();
    final parsed = parseTripText(_nl.text, base: _req);
    setState(() {
      _nlTried = true;
      _understood = parsed.found;
      if (!parsed.isEmpty) {
        _req = parsed.request;
        _budget.text = _req.budgetTotal.toString();
      }
    });
  }

  void _setBudget(int v) {
    _budget.text = v.toString();
    _update(_req.copyWith(budgetTotal: v));
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
      initialDateRange: _req.hasDates ? DateTimeRange(start: _req.startDate!, end: _req.endDate!) : null,
    );
    if (range != null) _update(_req.copyWith(startDate: range.start, endDate: range.end));
  }

  Future<void> _create() async {
    setState(() => _generating = true);
    try {
      final itinerary = await ref.read(tripRepositoryProvider).generate(_req);
      if (!mounted) return;
      await ref.read(tripsProvider.notifier).add(itinerary);
      if (mounted) context.pushReplacement('/trip/${itinerary.id}');
    } catch (_) {
      if (!mounted) return;
      setState(() => _generating = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).errorGeneric)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_generating) return _Generating(label: l10n.createPlan);

    final isLast = _step == _totalSteps - 1;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(onPressed: () => context.pop(), icon: const Icon(Icons.close_rounded)),
        title: Text(l10n.newTrip),
        actions: [Padding(padding: const EdgeInsets.only(right: 20), child: Center(child: Text(l10n.stepOf(_step + 1, _totalSteps), style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w500))))],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: LinearProgressIndicator(value: (_step + 1) / _totalSteps, minHeight: 3, backgroundColor: AppColors.line, color: AppColors.accent),
        ),
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(child: ListView(padding: const EdgeInsets.all(20), children: [[_who, _whenBudget, _confirm][_step](context, l10n)])),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Row(children: [
              if (_step > 0) ...[
                Expanded(child: OutlinedButton(onPressed: () => setState(() => _step--), child: Text(l10n.back))),
                const SizedBox(width: 12),
              ],
              Expanded(
                flex: 2,
                child: PrimaryButton(label: isLast ? l10n.createPlan : l10n.next, onPressed: isLast ? _create : () => setState(() => _step++)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  // ---- Bước 1: ai đi -------------------------------------------------------
  Widget _who(BuildContext context, AppLocalizations l10n) {
    final samples = [
      const LText('2 adults + 1 toddler, 3 days, 15M, seafood and beaches, avoid long walks', 'Gia đình 2 người lớn, 1 bé 2 tuổi, 3 ngày, 15 triệu, thích hải sản và biển, ít đi bộ'),
      const LText('Couple, 4 days, 25M, culture and food', 'Cặp đôi, 4 ngày, 25 triệu, thích văn hoá và ẩm thực'),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(AppRadius.medium)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.auto_awesome_rounded, color: AppColors.accent, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(context.t(const LText('Describe your trip in your own words', 'Mô tả chuyến đi bằng lời của bạn')), style: const TextStyle(fontWeight: FontWeight.w700))),
          ]),
          const SizedBox(height: 10),
          TextField(
            controller: _nl,
            minLines: 2,
            maxLines: 4,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(filled: true, fillColor: Colors.white, hintText: context.t(samples.first), hintMaxLines: 3),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 6, children: [
            for (final sample in samples) ActionChip(label: Text(context.t(sample), maxLines: 1, overflow: TextOverflow.ellipsis), onPressed: () => setState(() => _nl.text = context.t(sample))),
          ]),
          const SizedBox(height: 8),
          PrimaryButton(small: true, icon: Icons.auto_fix_high_rounded, label: context.t(const LText('Fill in for me', 'Điền giúp tôi')), onPressed: _understand),
          if (_nlTried) ...[
            const SizedBox(height: 12),
            if (_understood.isEmpty)
              Text(context.t(const LText('I couldn\'t find trip details in that. Try mentioning who is going, how many days and your budget.', 'Tôi chưa thấy thông tin chuyến đi trong câu này. Hãy thử nêu ai đi, bao nhiêu ngày và ngân sách.')), style: const TextStyle(color: AppColors.danger, fontSize: 13))
            else ...[
              Text(context.t(const LText('I understood:', 'Tôi hiểu là:')), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [
                if (_understood.contains('adults')) _Understood('${_req.adults} ${l10n.adults.toLowerCase()}'),
                if (_understood.contains('children')) _Understood('${_req.children} ${l10n.children.toLowerCase()} (${_req.childrenAges.map((a) => '${a}y').join(', ')})'),
                if (_understood.contains('days')) _Understood(l10n.daysCount(_req.numDays)),
                if (_understood.contains('budget')) _Understood(formatVnd(_req.budgetTotal)),
                if (_understood.contains('interests')) _Understood(_req.interests.join(', ')),
                if (_understood.contains('pace')) _Understood(_req.pace.name),
                if (_understood.contains('stroller')) _Understood(l10n.stroller),
              ]),
              const SizedBox(height: 6),
              Text(context.t(const LText('The next steps are filled in — adjust anything you like.', 'Các bước tiếp theo đã được điền — bạn chỉnh tuỳ ý.')), style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
            ],
          ],
        ]),
      ),
      const SizedBox(height: 22),
      Text(l10n.whoTravelling, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      _Counter(label: l10n.adults, value: _req.adults, min: 1, onChanged: (v) => _update(_req.copyWith(adults: v))),
      const Divider(),
      _Counter(
        label: l10n.children,
        value: _req.children,
        onChanged: (v) {
          final ages = [..._req.childrenAges];
          while (ages.length < v) {
            ages.add(2);
          }
          _update(_req.copyWith(childrenAges: ages.sublist(0, v)));
        },
      ),
      for (var i = 0; i < _req.childrenAges.length; i++)
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 4),
          child: Row(children: [
            Expanded(child: Text('${l10n.children} ${i + 1}', style: const TextStyle(color: AppColors.muted))),
            DropdownButton<int>(
              value: _req.childrenAges[i],
              underline: const SizedBox.shrink(),
              items: [for (var a = 0; a <= 17; a++) DropdownMenuItem(value: a, child: Text('$a'))],
              onChanged: (a) => _update(_req.copyWith(childrenAges: [..._req.childrenAges]..[i] = a ?? 2)),
            ),
          ]),
        ),
      const Divider(),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l10n.stroller, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        value: _req.stroller,
        onChanged: (v) => _update(_req.copyWith(stroller: v)),
      ),
    ]);
  }

  // ---- Bước 2: thời gian, ngân sách, sở thích, nhịp độ ---------------------
  Widget _whenBudget(BuildContext context, AppLocalizations l10n) {
    final locale = Localizations.localeOf(context).toString();
    final fmt = DateFormat.yMMMd(locale);
    final interests = {
      'food': l10n.interestFood,
      'beach': l10n.interestBeach,
      'culture': l10n.interestCulture,
      'history': l10n.interestHistory,
      'nature': l10n.interestNature,
      'nightlife': l10n.interestNightlife,
      'shopping': l10n.interestShopping,
      'relax': l10n.interestRelax,
    };
    final paces = {Pace.relaxed: l10n.paceRelaxed, Pace.normal: l10n.paceNormal, Pace.busy: l10n.paceBusy};

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(l10n.whenAndBudget, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 18),
      InkWell(
        borderRadius: BorderRadius.circular(AppRadius.medium),
        onTap: _pickDates,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(AppRadius.medium)),
          child: Row(children: [
            const Icon(Icons.calendar_month_rounded, color: AppColors.accent),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_req.hasDates ? '${fmt.format(_req.startDate!)} → ${fmt.format(_req.endDate!)}' : l10n.startDate, style: const TextStyle(fontWeight: FontWeight.w600)),
                if (_req.hasDates) Text(l10n.daysCount(_req.numDays), style: const TextStyle(color: AppColors.muted, fontSize: 13)),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ]),
        ),
      ),
      const SizedBox(height: 22),
      TextField(
        controller: _budget,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: l10n.budgetTotal, suffixText: '₫'),
        onChanged: (v) => _update(_req.copyWith(budgetTotal: int.tryParse(v.replaceAll(RegExp(r'\D'), '')) ?? 0)),
      ),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final v in [5000000, 10000000, 15000000, 25000000, 50000000]) _Choice(label: '${v ~/ 1000000}M', selected: _req.budgetTotal == v, onTap: () => _setBudget(v)),
      ]),
      const SizedBox(height: 26),
      Text(l10n.interests, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final e in interests.entries)
          _Choice(
            label: e.value,
            selected: _req.interests.contains(e.key),
            onTap: () => _update(_req.copyWith(interests: _req.interests.contains(e.key) ? ({..._req.interests}..remove(e.key)) : {..._req.interests, e.key})),
          ),
      ]),
      const SizedBox(height: 26),
      Text(l10n.pace, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 10),
      Row(children: [
        for (final e in paces.entries) ...[
          Expanded(child: _Choice(label: e.value, selected: _req.pace == e.key, center: true, onTap: () => _update(_req.copyWith(pace: e.key)))),
          if (e.key != Pace.busy) const SizedBox(width: 8),
        ],
      ]),
    ]);
  }

  // ---- Bước 3: xác nhận ----------------------------------------------------
  Widget _confirm(BuildContext context, AppLocalizations l10n) {
    final locale = Localizations.localeOf(context).toString();
    final fmt = DateFormat.yMMMd(locale);
    Widget row(IconData icon, String text) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(children: [
            Icon(icon, size: 22),
            const SizedBox(width: 16),
            Expanded(child: Text(text, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15.5))),
          ]),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(l10n.tripSummary, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      row(Icons.calendar_month_outlined, _req.hasDates ? '${fmt.format(_req.startDate!)} → ${fmt.format(_req.endDate!)} · ${l10n.daysCount(_req.numDays)}' : '-'),
      const Divider(),
      row(Icons.groups_outlined, '${l10n.adults}: ${_req.adults} · ${l10n.children}: ${_req.children}${_req.stroller ? ' · ${l10n.stroller}' : ''}'),
      const Divider(),
      row(Icons.payments_outlined, formatVnd(_req.budgetTotal)),
      const Divider(),
      row(Icons.favorite_border_rounded, _req.interests.join(', ')),
      const Divider(),
      row(Icons.speed_outlined, _req.pace.name),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppRadius.medium)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.muted),
          const SizedBox(width: 10),
          Expanded(child: Text(l10n.aiGeneratedNote, style: const TextStyle(color: AppColors.muted, fontSize: 13, height: 1.4))),
        ]),
      ),
    ]);
  }
}

/// Lựa chọn dạng khung chữ nhật: chọn = viền đen + nền xám nhạt.
class _Choice extends StatelessWidget {
  const _Choice({required this.label, required this.selected, required this.onTap, this.center = false});
  final String label;
  final bool selected;
  final bool center;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          alignment: center ? Alignment.center : null,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          decoration: BoxDecoration(
            color: selected ? AppColors.accentSoft : Colors.white,
            border: Border.all(color: selected ? AppColors.accent : AppColors.line, width: selected ? 1.6 : 1),
            borderRadius: BorderRadius.circular(AppRadius.medium),
          ),
          child: Text(label, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: selected ? AppColors.accent : AppColors.ink)),
        ),
      );
}

class _Counter extends StatelessWidget {
  const _Counter({required this.label, required this.value, required this.onChanged, this.min = 0});
  final String label;
  final int value;
  final int min;
  final ValueChanged<int> onChanged;

  Widget _btn(IconData icon, VoidCallback? onTap) => InkResponse(
        onTap: onTap,
        radius: 24,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: onTap == null ? AppColors.line : AppColors.accent)),
          child: Icon(icon, size: 20, color: onTap == null ? AppColors.line : AppColors.accent),
        ),
      );

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16))),
          _btn(Icons.remove_rounded, value > min ? () => onChanged(value - 1) : null),
          SizedBox(width: 44, child: Text('$value', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17))),
          _btn(Icons.add_rounded, value < 20 ? () => onChanged(value + 1) : null),
        ]),
      );
}

class _Understood extends StatelessWidget {
  const _Understood(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)), borderRadius: BorderRadius.circular(AppRadius.small)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.check_rounded, size: 14, color: AppColors.teal), const SizedBox(width: 4), Flexible(child: Text(text, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)))]),
      );
}

/// Màn hình agent đang làm việc: hiện từng bước (mô phỏng luồng SSE `/jobs/{id}/events`).
class _Generating extends StatefulWidget {
  const _Generating({required this.label});
  final String label;

  @override
  State<_Generating> createState() => _GeneratingState();
}

class _GeneratingState extends State<_Generating> {
  int _step = 0;

  static const _steps = [
    LText('Understanding your request', 'Hiểu yêu cầu của bạn'),
    LText('Finding places that fit', 'Tìm địa điểm phù hợp'),
    LText('Optimizing the route', 'Tối ưu tuyến đường'),
    LText('Checking weather & local events', 'Kiểm tra thời tiết & sự kiện'),
    LText('Estimating costs', 'Ước tính chi phí'),
  ];

  @override
  void initState() {
    super.initState();
    _tick();
  }

  Future<void> _tick() async {
    for (var i = 1; i <= _steps.length; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 480));
      if (!mounted) return;
      setState(() => _step = i);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(fit: StackFit.expand, children: [
          const Photo('assets/images/hero.jpg', radius: 0, alignment: Alignment(-0.35, 0)),
          const ColoredBox(color: Color(0xB30A2540)),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${widget.label}…', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 26)),
                const SizedBox(height: 26),
                for (var i = 0; i < _steps.length; i++)
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 300),
                    opacity: i <= _step ? 1 : 0.35,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(children: [
                        SizedBox(
                          width: 24,
                          height: 24,
                          child: i < _step
                              ? const Icon(Icons.check_circle_rounded, color: Color(0xFF5EEAD4))
                              : (i == _step ? const Padding(padding: EdgeInsets.all(3), child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white)) : const Icon(Icons.circle_outlined, color: Colors.white54, size: 20)),
                        ),
                        const SizedBox(width: 14),
                        Text(context.t(_steps[i]), style: const TextStyle(color: Colors.white, fontSize: 16)),
                      ]),
                    ),
                  ),
              ]),
            ),
          ),
        ]),
      );
}
