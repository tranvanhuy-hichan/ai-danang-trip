import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_theme.dart';
import '../../data/merchant_store.dart';
import '../../shared/format.dart';
import '../../shared/lang.dart';
import '../../shared/widgets/event_form_dialog.dart';

class MerchantBusinessScreen extends ConsumerStatefulWidget {
  const MerchantBusinessScreen({super.key});

  @override
  ConsumerState<MerchantBusinessScreen> createState() => _MerchantBusinessScreenState();
}

class _MerchantBusinessScreenState extends ConsumerState<MerchantBusinessScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  Map<String, dynamic> _verif = const {};
  List<Map<String, dynamic>> _vouchers = const [];
  List<Map<String, dynamic>> _tickets = const [];
  List<Map<String, dynamic>> _campaigns = const [];
  List<Map<String, dynamic>> _events = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 5, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final api = ref.read(merchantApiProvider);
    try {
      final res = await Future.wait([api.getVerification(), api.vouchers(), api.ticketTypes(), api.campaigns(), api.events()]);
      if (!mounted) return;
      setState(() {
        _verif = res[0] as Map<String, dynamic>;
        _vouchers = res[1] as List<Map<String, dynamic>>;
        _tickets = res[2] as List<Map<String, dynamic>>;
        _campaigns = res[3] as List<Map<String, dynamic>>;
        _events = res[4] as List<Map<String, dynamic>>;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitVerification() async {
    final nameCtrl = TextEditingController();
    final taxCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final docUrls = <Map<String, String>>[];
    var uploading = false;

    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setSt) => AlertDialog(
          title: Text(c.t(const LText('Business verification', 'Xác thực doanh nghiệp'))),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: nameCtrl, decoration: InputDecoration(labelText: c.t(const LText('Business name', 'Tên doanh nghiệp')))),
              TextField(controller: taxCtrl, decoration: InputDecoration(labelText: c.t(const LText('Tax code', 'Mã số thuế')))),
              TextField(controller: phoneCtrl, decoration: InputDecoration(labelText: c.t(const LText('Phone', 'Số điện thoại')))),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: uploading
                    ? null
                    : () async {
                        final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600);
                        if (f == null) return;
                        setSt(() => uploading = true);
                        try {
                          final url = await ref.read(placesApiProvider).uploadPhoto(f);
                          setSt(() => docUrls.add({'kind': docUrls.isEmpty ? 'business_license' : 'storefront_photo', 'url': url}));
                        } finally {
                          setSt(() => uploading = false);
                        }
                      },
                icon: const Icon(Icons.upload_file_rounded),
                label: Text(uploading ? '...' : '${c.t(const LText('Upload document/photo', 'Tải giấy phép / ảnh mặt tiền'))} (${docUrls.length})'),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.t(const LText('Cancel', 'Huỷ')))),
            FilledButton(onPressed: docUrls.isEmpty || nameCtrl.text.trim().length < 2 ? null : () => Navigator.pop(c, true), child: Text(c.t(const LText('Submit', 'Gửi hồ sơ')))),
          ],
        ),
      ),
    );
    if (ok == true) {
      await ref.read(merchantApiProvider).submitVerification(
            businessName: nameCtrl.text.trim(),
            taxCode: taxCtrl.text.trim(),
            phone: phoneCtrl.text.trim(),
            documents: docUrls,
          );
      await _load();
    }
  }

  Future<void> _redeemOrCheckin({required bool isTicket}) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(c.t(isTicket ? const LText('Ticket check-in', 'Soát vé QR') : const LText('Redeem voucher', 'Đổi mã voucher'))),
        content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(labelText: 'QR Token / Code')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.t(const LText('Cancel', 'Huỷ')))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(c.t(const LText('Confirm', 'Xác nhận')))),
        ],
      ),
    );
    if (ok != true || ctrl.text.trim().isEmpty) return;
    try {
      final api = ref.read(merchantApiProvider);
      if (isTicket) {
        await api.checkinBooking(ctrl.text.trim());
      } else {
        await api.redeemVoucher(ctrl.text.trim());
      }
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t(const LText('Success!', 'Thành công!')))));
      await _load();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t(const LText('Invalid or already used code', 'Mã không hợp lệ hoặc đã dùng')))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final places = ref.watch(merchantPlacesProvider);
    final api = ref.read(merchantApiProvider);
    final status = _verif['verification_status'] as String? ?? 'unverified';
    final latest = _verif['latest'] as Map<String, dynamic>?;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.t(const LText('Business Tools', 'Kinh doanh & Ưu đãi'))),
        actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded))],
        bottom: TabBar(controller: _tabs, isScrollable: true, tabs: [
          Tab(text: context.t(const LText('Verification', 'Xác thực'))),
          Tab(text: context.t(const LText('Vouchers', 'Voucher'))),
          Tab(text: context.t(const LText('Tickets', 'Đặt vé'))),
          Tab(text: context.t(const LText('Sponsored', 'Quảng bá'))),
          Tab(text: context.t(const LText('Events', 'Sự kiện'))),
        ]),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(controller: _tabs, children: [
              // 1. Verification
              ListView(padding: const EdgeInsets.all(20), children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(status == 'verified' ? Icons.verified_rounded : Icons.verified_user_outlined, color: status == 'verified' ? AppColors.teal : AppColors.accent, size: 32),
                  title: Text('${context.t(const LText('Status', 'Trạng thái'))}: $status', style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: latest?['reason'] != null ? Text('${latest!['reason']}', style: const TextStyle(color: AppColors.danger)) : null,
                ),
                const SizedBox(height: 16),
                if (status != 'verified')
                  FilledButton.icon(onPressed: _submitVerification, icon: const Icon(Icons.upload_rounded), label: Text(context.t(const LText('Submit verification documents', 'Nộp hồ sơ xác thực')))),
              ]),
              // 2. Vouchers
              ListView(padding: const EdgeInsets.all(16), children: [
                Row(children: [
                  Expanded(child: OutlinedButton.icon(onPressed: () => _redeemOrCheckin(isTicket: false), icon: const Icon(Icons.qr_code_scanner_rounded), label: Text(context.t(const LText('Redeem QR', 'Quét đổi voucher'))))),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () async {
                        final codeCtrl = TextEditingController();
                        final valCtrl = TextEditingController(text: '15');
                        var happyHour = false;
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (c) => StatefulBuilder(
                            builder: (c, setSt) => AlertDialog(
                              title: Text(c.t(const LText('New voucher', 'Tạo voucher'))),
                              content: Column(mainAxisSize: MainAxisSize.min, children: [
                                TextField(controller: codeCtrl, decoration: const InputDecoration(labelText: 'Code (vd: DANANG15)')),
                                const SizedBox(height: 8),
                                TextField(controller: valCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Discount %')),
                                const SizedBox(height: 8),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(c.t(const LText('Happy Hour (14:00–17:00)', 'Khung giờ vàng (14:00–17:00)')), style: const TextStyle(fontSize: 13.5)),
                                  value: happyHour,
                                  onChanged: (v) => setSt(() => happyHour = v),
                                ),
                              ]),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.t(const LText('Cancel', 'Huỷ')))),
                                FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(c.t(const LText('Create', 'Tạo')))),
                              ],
                            ),
                          ),
                        );
                        if (ok == true && codeCtrl.text.trim().isNotEmpty) {
                          await api.createVoucher({
                            if (places.isNotEmpty && places.first.id != null) 'poi_id': places.first.id,
                            'code': codeCtrl.text.trim().toUpperCase(),
                            'kind': 'percent',
                            'value': int.tryParse(valCtrl.text) ?? 10,
                            if (happyHour) 'time_window': {'from': '14:00', 'to': '17:00'},
                          });
                          await _load();
                        }
                      },
                      icon: const Icon(Icons.add_rounded),
                      label: Text(context.t(const LText('New', 'Tạo mới'))),
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
                for (final v in _vouchers)
                  ListTile(
                    title: Text('${v['code']} · ${v['value']}${v['kind'] == 'percent' ? '%' : 'đ'}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${v['poi_name'] ?? 'All'} · ${v['used']}/${v['quota']} used'),
                    trailing: IconButton(icon: const Icon(Icons.delete_outline, color: AppColors.danger), onPressed: () async { await api.deleteVoucher(v['id'] as String); await _load(); }),
                  ),
              ]),
              // 3. Tickets
              ListView(padding: const EdgeInsets.all(16), children: [
                Row(children: [
                  Expanded(child: OutlinedButton.icon(onPressed: () => _redeemOrCheckin(isTicket: true), icon: const Icon(Icons.qr_code_scanner_rounded), label: Text(context.t(const LText('Check-in QR', 'Soát vé QR'))))),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: places.isEmpty
                          ? null
                          : () async {
                              final nameCtrl = TextEditingController(text: 'Vé vào cổng');
                              final priceCtrl = TextEditingController(text: '100000');
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (c) => AlertDialog(
                                  title: Text(c.t(const LText('New ticket type', 'Thêm loại vé'))),
                                  content: Column(mainAxisSize: MainAxisSize.min, children: [
                                    TextField(controller: nameCtrl, decoration: InputDecoration(labelText: c.t(const LText('Ticket name', 'Tên vé')))),
                                    TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: c.t(const LText('Price (VND)', 'Giá (VND)')))),
                                  ]),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.t(const LText('Cancel', 'Huỷ')))),
                                    FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(c.t(const LText('Create', 'Tạo')))),
                                  ],
                                ),
                              );
                              if (ok == true && places.first.id != null) {
                                await api.createTicketType({'poi_id': places.first.id, 'name': nameCtrl.text.trim(), 'price': int.tryParse(priceCtrl.text) ?? 100000});
                                await _load();
                              }
                            },
                      icon: const Icon(Icons.add_rounded),
                      label: Text(context.t(const LText('Add ticket', 'Thêm vé'))),
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
                for (final t in _tickets)
                  ListTile(
                    title: Text('${t['name']} · ${money((t['price'] as num).toInt())}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${t['poi_name'] ?? ''} · Cap ${t['capacity_per_slot'] ?? '—'}'),
                  ),
              ]),
              // 4. Sponsored Campaigns
              ListView(padding: const EdgeInsets.all(16), children: [
                FilledButton.icon(
                  onPressed: places.isEmpty
                      ? null
                      : () async {
                          final budgetCtrl = TextEditingController(text: '500000');
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (c) => AlertDialog(
                              title: Text(c.t(const LText('New sponsored campaign', 'Tạo chiến dịch quảng bá'))),
                              content: TextField(controller: budgetCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: c.t(const LText('Budget (VND)', 'Ngân sách (VND)')))),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.t(const LText('Cancel', 'Huỷ')))),
                                FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(c.t(const LText('Submit', 'Gửi duyệt')))),
                              ],
                            ),
                          );
                          if (ok == true && places.first.id != null) {
                            await api.createCampaign({'poi_id': places.first.id, 'plan': 'featured_feed', 'budget': int.tryParse(budgetCtrl.text) ?? 500000, 'days': 7});
                            await _load();
                          }
                        },
                  icon: const Icon(Icons.campaign_rounded),
                  label: Text(context.t(const LText('Create campaign', 'Tạo chiến dịch'))),
                ),
                const SizedBox(height: 12),
                for (final c in _campaigns)
                  ListTile(
                    title: Text('${c['poi_name'] ?? ''} · ${c['plan']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${money((c['budget'] as num).toInt())} · ${c['status']}'),
                  ),
              ]),
              // 5. Special Events
              ListView(padding: const EdgeInsets.all(16), children: [
                FilledButton.icon(
                  onPressed: places.where((p) => p.id != null).isEmpty
                      ? null
                      : () async {
                          final body = await showEventFormDialog(
                            context,
                            places: [for (final p in places) if (p.id != null) (id: p.id!, name: p.name)],
                          );
                          if (body != null) {
                            await api.createEvent(body);
                            await _load();
                          }
                        },
                  icon: const Icon(Icons.event_available_rounded),
                  label: Text(context.t(const LText('Add special event', 'Thêm sự kiện đặc biệt'))),
                ),
                const SizedBox(height: 12),
                for (final e in _events)
                  ListTile(
                    title: Text('${(e['title_i18n'] as Map?)?['vi'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${e['poi_name'] ?? ''} · ${e['time_of_day_start'] ?? ''}–${e['time_of_day_end'] ?? ''} · ${e['rrule'] ?? e['start_at'].toString().substring(0, 10)} · ${e['status']}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                      onPressed: () async {
                        await api.deleteEvent(e['id'] as String);
                        await _load();
                      },
                    ),
                  ),
              ]),
            ]),
    );
  }
}
