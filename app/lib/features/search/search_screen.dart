import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../data/catalog_api.dart';
import '../../data/pois.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/lang.dart';
import '../../shared/models/poi.dart';
import '../../shared/widgets/photo.dart';
import '../../shared/widgets/poi_card.dart';

String _fold(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[àáạảãâầấậẩẫăằắặẳẵ]'), 'a')
    .replaceAll(RegExp('[èéẹẻẽêềếệểễ]'), 'e')
    .replaceAll(RegExp('[ìíịỉĩ]'), 'i')
    .replaceAll(RegExp('[òóọỏõôồốộổỗơờớợởỡ]'), 'o')
    .replaceAll(RegExp('[ùúụủũưừứựửữ]'), 'u')
    .replaceAll(RegExp('[ỳýỵỷỹ]'), 'y')
    .replaceAll('đ', 'd');

bool _matches(Poi p, String q) {
  final hay = _fold([p.name, p.nameVi, p.area, p.type, ...p.tags].join(' '));
  return _fold(q).split(' ').where((w) => w.isNotEmpty).every(hay.contains);
}

final _resultsProvider = FutureProvider.autoDispose.family<List<Poi>, String>((ref, query) async {
  final live = ref.watch(liveCatalogProvider);
  if (!live) return [...allPois, ...extraPois].where((poi) => _matches(poi, query)).toList();
  final api = ref.watch(catalogApiProvider);
  await Future<void>.delayed(const Duration(milliseconds: 250));
  if (!ref.mounted) return [];
  return api.list('/pois/search', query: {'q': query});
});

/// Tìm kiếm địa điểm: không phân biệt dấu tiếng Việt, tìm theo tên/khu vực/loại/chủ đề.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final query = _q.trim();
    final remote = query.isEmpty ? null : ref.watch(_resultsProvider(query));
    final results = remote?.value ?? const <Poi>[];
    final quick = <(String, String)>[
      (l10n.interestFood, 'food'),
      (l10n.interestBeach, 'beach'),
      (l10n.interestCulture, 'culture'),
      (l10n.interestHistory, 'history'),
      (l10n.interestNightlife, 'nightlife'),
      (l10n.interestShopping, 'shopping'),
    ];

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => context.pop()),
        titleSpacing: 0,
        title: TextField(
          controller: _controller,
          autofocus: true,
          maxLength: 120,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(hintText: l10n.searchHint, counterText: '', border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false),
          onChanged: (v) => setState(() => _q = v),
        ),
        actions: [if (_q.isNotEmpty) IconButton(onPressed: () => setState(() {_controller.clear(); _q = '';}), icon: const Icon(Icons.close_rounded))],
        bottom: const PreferredSize(preferredSize: Size.fromHeight(1), child: Divider()),
      ),
      body: _q.trim().isEmpty
          ? ListView(padding: const EdgeInsets.all(20), children: [
              Text(context.t(const LText('Popular searches', 'Tìm kiếm phổ biến')), style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final c in quick)
                  ActionChip(
                    label: Text(c.$1),
                    onPressed: () => setState(() {
                      _controller.text = c.$2;
                      _q = c.$2;
                    }),
                  ),
              ]),
            ])
          : remote!.isLoading
              ? const Center(child: CircularProgressIndicator())
              : remote.hasError
                  ? Center(child: TextButton(
                      onPressed: () => ref.invalidate(_resultsProvider(query)),
                      child: Text(l10n.retry),
                    ))
              : results.isEmpty
              ? Center(child: Padding(padding: const EdgeInsets.all(32), child: Text(context.t(LText('No places found for "$_q"', 'Không tìm thấy địa điểm cho "$_q"')), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 16))))
              : ListView.separated(
                  itemCount: results.length,
                  separatorBuilder: (_, _) => const Divider(indent: 20, endIndent: 20),
                  itemBuilder: (_, i) {
                    final p = results[i];
                    return InkWell(
                      onTap: () => openPoi(context, p, 'search-${p.id}'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        child: Row(children: [
                          Hero(tag: 'search-${p.id}', child: SizedBox(width: 72, height: 72, child: Photo(p.image, thumbnailWidth: 72))),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(p.nameFor(context.lang), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                              const SizedBox(height: 2),
                              Text(p.area, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                              const SizedBox(height: 2),
                              Row(children: [RatingText(p.rating), const SizedBox(width: 10), priceLevelText(p.priceLevel)]),
                            ]),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
                        ]),
                      ),
                    );
                  },
                ),
    );
  }
}
