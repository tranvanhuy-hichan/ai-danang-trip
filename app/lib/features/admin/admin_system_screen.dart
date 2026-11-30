import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/admin_api.dart';
import '../../shared/lang.dart';
import '../../shared/widgets/language_sheet.dart';

class AdminSystemScreen extends ConsumerStatefulWidget {
  const AdminSystemScreen({super.key});

  @override
  ConsumerState<AdminSystemScreen> createState() => _AdminSystemScreenState();
}

class _AdminSystemScreenState extends ConsumerState<AdminSystemScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  List<Map<String, dynamic>> _users = const [];
  List<Map<String, dynamic>> _campaigns = const [];
  List<Map<String, dynamic>> _agentLogs = const [];
  List<Map<String, dynamic>> _audit = const [];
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
      final res = await Future.wait([api.users(), api.campaigns(), api.agentLogs(), api.auditLog()]);
      if (!mounted) return;
      setState(() {
        _users = res[0];
        _campaigns = res[1];
        _agentLogs = res[2];
        _audit = res[3];
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final api = ref.read(adminApiProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t(const LText('System & Users', 'Hệ thống & Tài khoản'))),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
          IconButton(onPressed: () => showLanguageSheet(context), icon: const Icon(Icons.language_rounded)),
          IconButton(onPressed: () => ref.read(authProvider.notifier).signOut(), icon: const Icon(Icons.logout_rounded, color: AppColors.danger)),
        ],
        bottom: TabBar(controller: _tabs, isScrollable: true, tabs: [
          Tab(text: context.t(const LText('Users', 'Người dùng'))),
          Tab(text: context.t(const LText('Campaigns', 'Quảng bá'))),
          Tab(text: context.t(const LText('AI Logs', 'Giám sát AI'))),
          Tab(text: context.t(const LText('Audit Log', 'Nhật ký'))),
        ]),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(controller: _tabs, children: [
              ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _users.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (_, i) {
                  final u = _users[i];
                  final locked = u['status'] == 'locked';
                  return ListTile(
                    title: Text(u['display_name'] as String? ?? u['email'] as String? ?? 'Guest', style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${u['email'] ?? '—'} · ${u['role']} ${u['admin_role'] ?? ''} · ${u['status']}'),
                    trailing: u['role'] == 'admin'
                        ? null
                        : OutlinedButton(
                            onPressed: () async {
                              await api.updateUser(u['id'] as String, status: locked ? 'active' : 'locked');
                              await _load();
                            },
                            child: Text(context.t(locked ? const LText('Unlock', 'Mở khoá') : const LText('Lock', 'Khoá'))),
                          ),
                  );
                },
              ),
              ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _campaigns.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (_, i) {
                  final c = _campaigns[i];
                  return ListTile(
                    title: Text('${c['poi_name'] ?? ''} · ${c['plan']}'),
                    subtitle: Text('${c['merchant_name']} · ${c['status']}'),
                    trailing: c['status'] == 'pending'
                        ? Row(mainAxisSize: MainAxisSize.min, children: [
                            IconButton(icon: const Icon(Icons.check, color: AppColors.teal), onPressed: () async { await api.approveCampaign(c['id'] as String); await _load(); }),
                            IconButton(icon: const Icon(Icons.close, color: AppColors.danger), onPressed: () async { await api.rejectCampaign(c['id'] as String); await _load(); }),
                          ])
                        : Chip(label: Text('${c['status']}')),
                  );
                },
              ),
              ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _agentLogs.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (_, i) {
                  final j = _agentLogs[i];
                  return ListTile(
                    title: Text('${j['kind']} · ${j['status']}'),
                    subtitle: Text('Steps: ${j['step_count']} · Tokens: ${j['cost_tokens']} · ${j['created_at']}'),
                  );
                },
              ),
              ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _audit.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (_, i) {
                  final a = _audit[i];
                  return ListTile(
                    title: Text('${a['entity']} · ${a['action']}'),
                    subtitle: Text('${a['actor_email'] ?? 'system'} · ${a['at']}'),
                  );
                },
              ),
            ]),
    );
  }
}
