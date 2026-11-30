import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../data/admin_api.dart';
import '../../data/merchant_store.dart';
import '../../shared/lang.dart';
import '../../shared/widgets/photo.dart';

class AdminModerationScreen extends ConsumerStatefulWidget {
  const AdminModerationScreen({super.key});

  @override
  ConsumerState<AdminModerationScreen> createState() => _AdminModerationScreenState();
}

class _AdminModerationScreenState extends ConsumerState<AdminModerationScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  List<Map<String, dynamic>> _pois = const [];
  List<Map<String, dynamic>> _verifs = const [];
  List<Map<String, dynamic>> _reports = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _tabs.addListener(() {
      if (mounted) setState(() {});
    });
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
      final results = await Future.wait([api.pois(), api.verifications(), api.reports()]);
      if (!mounted) return;
      setState(() {
        _pois = results[0];
        _verifs = results[1];
        _reports = results[2];
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<String?> _askReason(String title) async {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: c, maxLines: 3, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t(const LText('Cancel', 'Huỷ')))),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: Text(ctx.t(const LText('Confirm', 'Xác nhận')))),
        ],
      ),
    );
  }

  Future<void> _run(Future<void> Function() fn) async {
    try {
      await fn();
      await _load();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t(const LText('Action failed', 'Thao tác thất bại')))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final api = ref.read(adminApiProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t(const LText('Moderation', 'Kiểm duyệt'))),
        actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded))],
        bottom: TabBar(controller: _tabs, tabs: [
          Tab(text: '${context.t(const LText('Places', 'Địa điểm'))} (${_pois.where((p) => p['status'] == 'pending_review').length})'),
          Tab(text: '${context.t(const LText('Partners', 'Đối tác'))} (${_verifs.where((v) => v['status'] == 'pending').length})'),
          Tab(text: '${context.t(const LText('Reports', 'Báo cáo'))} (${_reports.where((r) => r['status'] == 'open').length})'),
        ]),
      ),
      floatingActionButton: _tabs.index == 0
          ? FloatingActionButton.extended(
              onPressed: () async {
                final ok = await context.push<bool>('/admin/places/new');
                if (ok == true) _load();
              },
              icon: const Icon(Icons.add_rounded),
              label: Text(context.t(const LText('Add place', 'Thêm địa điểm'))),
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(controller: _tabs, children: [
              // 1. POIs
              ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _pois.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (_, i) {
                  final p = _pois[i];
                  final photos = (p['photos'] as List?)?.cast<String>() ?? const [];
                  final status = p['status'] as String? ?? '';
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(AppRadius.medium)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (photos.isNotEmpty) ...[Photo(photos.first, aspectRatio: 16 / 9), const SizedBox(height: 10)],
                      Row(children: [
                        Expanded(child: Text(p['name'] as String? ?? p['slug'] as String, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
                        Chip(label: Text(status, style: const TextStyle(fontSize: 11.5))),
                      ]),
                      Text('${p['address'] ?? ''} · ${p['merchant_name'] ?? 'Admin'}', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                      const SizedBox(height: 10),
                      Wrap(spacing: 8, children: [
                        if (status != 'approved')
                          FilledButton.icon(onPressed: () => _run(() => api.approvePoi(p['id'] as String)), icon: const Icon(Icons.check, size: 16), label: Text(context.t(const LText('Approve', 'Duyệt')))),
                        if (status != 'rejected')
                          OutlinedButton.icon(
                            onPressed: () async {
                              final r = await _askReason(context.t(const LText('Reject reason', 'Lý do từ chối')));
                              if (r != null && r.isNotEmpty) await _run(() => api.rejectPoi(p['id'] as String, r));
                            },
                            icon: const Icon(Icons.close, size: 16),
                            label: Text(context.t(const LText('Reject', 'Từ chối'))),
                          ),
                        if (status == 'approved')
                          TextButton(
                            onPressed: () => _run(() => api.suspendPoi(p['id'] as String, 'Suspended by admin')),
                            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                            child: Text(context.t(const LText('Suspend', 'Tạm ngưng'))),
                          ),
                        TextButton(onPressed: () => context.push('/poi/${p['slug']}'), child: Text(context.t(const LText('View', 'Xem')))),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final ok = await context.push<bool>('/admin/places/edit', extra: MerchantPlace.fromJson(p));
                            if (ok == true) _load();
                          },
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: Text(context.t(const LText('Edit', 'Sửa'))),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            final yes = await showDialog<bool>(
                              context: context,
                              builder: (c) => AlertDialog(
                                title: Text(c.t(const LText('Delete this place?', 'Xoá địa điểm này?'))),
                                content: Text(p['name'] as String? ?? ''),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.t(const LText('Cancel', 'Huỷ')))),
                                  TextButton(onPressed: () => Navigator.pop(c, true), style: TextButton.styleFrom(foregroundColor: AppColors.danger), child: Text(c.t(const LText('Delete', 'Xoá')))),
                                ],
                              ),
                            );
                            if (yes == true) await _run(() => ref.read(placesApiProvider).delete(p['id'] as String));
                          },
                          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                          icon: const Icon(Icons.delete_outline_rounded, size: 16),
                          label: Text(context.t(const LText('Delete', 'Xoá'))),
                        ),
                      ]),
                    ]),
                  );
                },
              ),
              // 2. Merchant Verifications
              ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _verifs.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (_, i) {
                  final v = _verifs[i];
                  final docs = (v['documents'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
                  final status = v['status'] as String? ?? '';
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(AppRadius.medium)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text(v['business_name'] as String? ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
                        Chip(label: Text(status)),
                      ]),
                      Text('MST: ${v['tax_code'] ?? '—'} · ${v['phone'] ?? ''} · ${v['email'] ?? ''}', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                      if (docs.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Wrap(spacing: 8, children: [for (final d in docs) Chip(label: Text('${d['kind']}'))]),
                        ),
                      if (status == 'pending') ...[
                        const SizedBox(height: 10),
                        Row(children: [
                          FilledButton(onPressed: () => _run(() => api.approveVerification(v['id'] as String)), child: Text(context.t(const LText('Approve', 'Duyệt')))),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () async {
                              final r = await _askReason(context.t(const LText('Reject reason', 'Lý do từ chối')));
                              if (r != null && r.isNotEmpty) await _run(() => api.rejectVerification(v['id'] as String, r));
                            },
                            child: Text(context.t(const LText('Reject', 'Từ chối'))),
                          ),
                        ]),
                      ],
                    ]),
                  );
                },
              ),
              // 3. Reports
              ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _reports.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (_, i) {
                  final r = _reports[i];
                  final status = r['status'] as String? ?? '';
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(AppRadius.medium)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text(r['poi_name'] as String? ?? r['poi_slug'] as String, style: const TextStyle(fontWeight: FontWeight.w700))),
                        Chip(label: Text(status)),
                      ]),
                      const SizedBox(height: 4),
                      Text(r['reason'] as String? ?? '', style: const TextStyle(fontSize: 14)),
                      Text('${r['reporter_email'] ?? 'Guest'}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                      if (status == 'open') ...[
                        const SizedBox(height: 10),
                        Wrap(spacing: 8, children: [
                          FilledButton(onPressed: () => _run(() => api.resolveReport(r['id'] as String, action: 'accepted', suspendPoi: true)), child: Text(context.t(const LText('Accept & Suspend POI', 'Chấp nhận & Tạm ngưng POI')))),
                          OutlinedButton(onPressed: () => _run(() => api.resolveReport(r['id'] as String, action: 'dismissed')), child: Text(context.t(const LText('Dismiss', 'Bỏ qua')))),
                        ]),
                      ],
                    ]),
                  );
                },
              ),
            ]),
    );
  }
}
