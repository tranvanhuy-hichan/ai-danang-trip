import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/admin_api.dart';
import '../../shared/lang.dart';
import '../../shared/widgets/event_form_dialog.dart';

class AdminContentScreen extends ConsumerStatefulWidget {
  const AdminContentScreen({super.key});

  @override
  ConsumerState<AdminContentScreen> createState() => _AdminContentScreenState();
}

class _AdminContentScreenState extends ConsumerState<AdminContentScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  List<Map<String, dynamic>> _events = const [];
  List<Map<String, dynamic>> _tags = const [];
  List<Map<String, dynamic>> _knowledge = const [];
  List<Map<String, dynamic>> _articles = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final api = ref.read(adminApiProvider);
    try {
      final res = await Future.wait([api.events(), api.tags(), api.knowledge(), api.articles()]);
      if (!mounted) return;
      setState(() {
        _events = res[0];
        _tags = res[1];
        _knowledge = res[2];
        _articles = res[3];
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addEvent() async {
    final api = ref.read(adminApiProvider);
    final pois = await api.pois();
    if (!mounted) return;
    final body = await showEventFormDialog(
      context,
      places: [for (final p in pois) (id: p['id'] as String, name: (p['name'] as String?) ?? (p['slug'] as String))],
    );
    if (body != null) {
      await api.createEvent(body);
      await _load();
    }
  }

  Future<void> _addTag() async {
    final code = TextEditingController();
    final vi = TextEditingController();
    final en = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(c.t(const LText('New tag', 'Thêm tag'))),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: code, decoration: const InputDecoration(labelText: 'Code (vd: street_food)')),
          TextField(controller: vi, decoration: InputDecoration(labelText: c.t(const LText('Name (VI)', 'Tên (VI)')))),
          TextField(controller: en, decoration: InputDecoration(labelText: c.t(const LText('Name (EN)', 'Tên (EN)')))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.t(const LText('Cancel', 'Huỷ')))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(c.t(const LText('Save', 'Lưu')))),
        ],
      ),
    );
    if (ok == true && code.text.trim().isNotEmpty) {
      await ref.read(adminApiProvider).createTag({'code': code.text.trim(), 'kind': 'interest', 'name_vi': vi.text.trim(), 'name_en': en.text.trim()});
      await _load();
    }
  }

  Future<void> _addKnowledge() async {
    final title = TextEditingController();
    final content = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(c.t(const LText('Add knowledge article', 'Thêm bài tri thức AI'))),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title, decoration: InputDecoration(labelText: c.t(const LText('Title', 'Tiêu đề')))),
          TextField(controller: content, maxLines: 5, decoration: InputDecoration(labelText: c.t(const LText('Content', 'Nội dung')))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.t(const LText('Cancel', 'Huỷ')))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(c.t(const LText('Publish', 'Xuất bản')))),
        ],
      ),
    );
    if (ok == true && title.text.trim().length >= 3 && content.text.trim().length >= 10) {
      await ref.read(adminApiProvider).createKnowledge({'kind': 'culture', 'title': title.text.trim(), 'lang': 'vi', 'content': content.text.trim()});
      await _load();
    }
  }

  Future<void> _addArticle() async {
    final title = TextEditingController();
    final body = TextEditingController();
    var kind = 'guide';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setSt) => AlertDialog(
          title: Text(c.t(const LText('New editorial guide', 'Thêm bài cẩm nang'))),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              initialValue: kind,
              items: const [
                DropdownMenuItem(value: 'guide', child: Text('Cẩm nang')),
                DropdownMenuItem(value: 'food', child: Text('Ẩm thực')),
                DropdownMenuItem(value: 'culture', child: Text('Văn hoá')),
                DropdownMenuItem(value: 'festival', child: Text('Lễ hội')),
              ],
              onChanged: (v) => setSt(() => kind = v ?? 'guide'),
            ),
            const SizedBox(height: 8),
            TextField(controller: title, decoration: InputDecoration(labelText: c.t(const LText('Title', 'Tiêu đề')))),
            const SizedBox(height: 8),
            TextField(controller: body, maxLines: 5, decoration: InputDecoration(labelText: c.t(const LText('Article body', 'Nội dung bài viết')))),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.t(const LText('Cancel', 'Huỷ')))),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(c.t(const LText('Publish', 'Xuất bản')))),
          ],
        ),
      ),
    );
    if (ok == true && title.text.trim().length >= 3 && body.text.trim().length >= 10) {
      await ref.read(adminApiProvider).createArticle({'kind': kind, 'title_vi': title.text.trim(), 'body_vi': body.text.trim()});
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final api = ref.read(adminApiProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t(const LText('Content & Data', 'Dữ liệu & Nội dung'))),
        actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded))],
        bottom: TabBar(controller: _tabs, isScrollable: true, tabs: [
          Tab(text: context.t(const LText('Events', 'Sự kiện'))),
          Tab(text: context.t(const LText('Tags', 'Tags'))),
          Tab(text: context.t(const LText('Knowledge', 'Tri thức AI'))),
          Tab(text: context.t(const LText('Guides', 'Cẩm nang'))),
        ]),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => [_addEvent, _addTag, _addKnowledge, _addArticle][_tabs.index](),
        child: const Icon(Icons.add_rounded),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(controller: _tabs, children: [
              ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _events.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (_, i) {
                  final e = _events[i];
                  final title = (e['title_i18n'] as Map?)?['vi'] ?? (e['title_i18n'] as Map?)?['en'] ?? '';
                  return ListTile(
                    title: Text('$title', style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${e['poi_name'] ?? 'Toàn TP'} · ${e['time_of_day_start'] ?? ''}–${e['time_of_day_end'] ?? ''} · ${e['rrule'] ?? e['start_at'].toString().substring(0, 10)} · ${e['status']}'),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (e['status'] == 'draft')
                        IconButton(
                          icon: const Icon(Icons.publish_rounded, color: AppColors.teal),
                          tooltip: context.t(const LText('Publish', 'Xuất bản')),
                          onPressed: () async {
                            await api.publishEvent(e['id'] as String);
                            await _load();
                          },
                        ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                        onPressed: () async {
                          await api.deleteEvent(e['id'] as String);
                          await _load();
                        },
                      ),
                    ]),
                  );
                },
              ),
              ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _tags.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (_, i) {
                  final t = _tags[i];
                  final name = (t['name_i18n'] as Map?)?['vi'] ?? t['code'];
                  return ListTile(
                    title: Text('$name (${t['code']})', style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${t['kind']}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                      onPressed: () async {
                        await api.deleteTag(t['id'] as String);
                        await _load();
                      },
                    ),
                  );
                },
              ),
              ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _knowledge.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (_, i) {
                  final k = _knowledge[i];
                  return ListTile(
                    title: Text(k['title'] as String? ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${k['kind']} · ${k['lang']} · ${k['chunk_count']} chunks'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                      onPressed: () async {
                        await api.deleteKnowledge(k['id'] as String);
                        await _load();
                      },
                    ),
                  );
                },
              ),
              ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _articles.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (_, i) {
                  final a = _articles[i];
                  return ListTile(
                    title: Text(a['title'] as String? ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${a['kind']} · ${a['status']}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                      onPressed: () async {
                        await api.deleteArticle(a['id'] as String);
                        await _load();
                      },
                    ),
                  );
                },
              ),
            ]),
    );
  }
}
