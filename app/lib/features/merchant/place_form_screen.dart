import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../data/merchant_store.dart';
import '../../data/poi_utils.dart';
import '../../shared/lang.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/photo.dart';

/// Đăng ký địa điểm mới (F09). Thanh "độ đầy đủ hồ sơ" khuyến khích điền đủ thông tin trước khi gửi duyệt.
class PlaceFormScreen extends ConsumerStatefulWidget {
  const PlaceFormScreen({super.key});

  @override
  ConsumerState<PlaceFormScreen> createState() => _PlaceFormScreenState();
}

class _PlaceFormScreenState extends ConsumerState<PlaceFormScreen> {
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _desc = TextEditingController();
  String _type = 'restaurant';
  int _price = 2;
  TimeOfDay _open = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _close = const TimeOfDay(hour: 22, minute: 0);
  final _amenities = <String>{};
  String? _photo;

  static const _photos = ['mi-quang', 'han-market', 'hoi-an', 'my-khe', 'linh-ung', 'dragon-bridge'];
  static const _types = [('restaurant', LText('Restaurant', 'Nhà hàng')), ('cafe', LText('Cafe', 'Quán cà phê')), ('attraction', LText('Attraction', 'Điểm tham quan')), ('craft_village', LText('Craft village', 'Làng nghề'))];

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _desc.dispose();
    super.dispose();
  }

  String _fmt(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  double get _completeness {
    var done = 0;
    if (_name.text.trim().length >= 3) done++;
    if (_address.text.trim().isNotEmpty) done++;
    if (_desc.text.trim().length >= 20) done++;
    if (_photo != null) done++;
    if (_amenities.isNotEmpty) done++;
    done++; // loại + giờ luôn có
    return done / 6;
  }

  bool get _canSubmit => _name.text.trim().length >= 3 && _address.text.trim().isNotEmpty && _photo != null;

  Future<void> _pickTime(bool open) async {
    final t = await showTimePicker(context: context, initialTime: open ? _open : _close);
    if (t != null) setState(() => open ? _open = t : _close = t);
  }

  void _submit() {
    final place = MerchantPlace(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: _name.text.trim(),
      type: _type,
      address: _address.text.trim(),
      description: _desc.text.trim().isEmpty ? _name.text.trim() : _desc.text.trim(),
      photo: 'assets/images/$_photo.jpg',
      open: _fmt(_open),
      close: _fmt(_close),
      priceLevel: _price,
      amenities: _amenities,
    );
    ref.read(merchantPlacesProvider.notifier).submit(place);
    context.pop();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t(const LText('Submitted for review', 'Đã gửi xét duyệt')))));
  }

  @override
  Widget build(BuildContext context) {
    final pct = _completeness;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => context.pop()),
        title: Text(context.t(const LText('Add a place', 'Thêm địa điểm'))),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(3), child: TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: pct), duration: const Duration(milliseconds: 300), builder: (_, v, _) => LinearProgressIndicator(value: v, minHeight: 3, backgroundColor: AppColors.line, color: pct >= 1 ? AppColors.teal : AppColors.accent))),
      ),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Text('${context.t(const LText('Profile completeness', 'Độ đầy đủ hồ sơ'))}: ${(pct * 100).round()}%', style: TextStyle(color: pct >= 1 ? AppColors.teal : AppColors.muted, fontWeight: FontWeight.w600, fontSize: 13)),
        const SizedBox(height: 16),
        TextField(controller: _name, onChanged: (_) => setState(() {}), textCapitalization: TextCapitalization.words, decoration: InputDecoration(labelText: context.t(const LText('Place name', 'Tên địa điểm')))),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final t in _types)
            ChoiceChip(label: Text(context.t(t.$2)), selected: _type == t.$1, onSelected: (_) => setState(() => _type = t.$1), selectedColor: AppColors.accentSoft, labelStyle: TextStyle(color: _type == t.$1 ? AppColors.accent : AppColors.ink, fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 14),
        TextField(controller: _address, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: context.t(const LText('Address / area', 'Địa chỉ / khu vực')), prefixIcon: const Icon(Icons.place_outlined))),
        const SizedBox(height: 14),
        TextField(controller: _desc, onChanged: (_) => setState(() {}), minLines: 3, maxLines: 5, decoration: InputDecoration(labelText: context.t(const LText('Description (20+ characters)', 'Mô tả (từ 20 ký tự)')))),
        const SizedBox(height: 20),
        Text(context.t(const LText('Opening hours', 'Giờ mở cửa')), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: OutlinedButton.icon(onPressed: () => _pickTime(true), icon: const Icon(Icons.schedule_rounded, size: 18), label: Text('${context.t(const LText('Opens', 'Mở'))} ${_fmt(_open)}'))),
          const SizedBox(width: 10),
          Expanded(child: OutlinedButton.icon(onPressed: () => _pickTime(false), icon: const Icon(Icons.schedule_rounded, size: 18), label: Text('${context.t(const LText('Closes', 'Đóng'))} ${_fmt(_close)}'))),
        ]),
        const SizedBox(height: 20),
        Text(context.t(const LText('Price level', 'Mức giá')), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        SegmentedButton<int>(
          showSelectedIcon: false,
          segments: [for (var i = 1; i <= 4; i++) ButtonSegment(value: i, label: Text('₫' * i))],
          selected: {_price},
          onSelectionChanged: (s) => setState(() => _price = s.first),
        ),
        const SizedBox(height: 20),
        Text(context.t(const LText('Facilities', 'Tiện ích')), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final a in const ['kid_chair', 'stroller_ok', 'wheelchair', 'aircon', 'parking', 'wifi', 'wc'])
            FilterChip(
              avatar: Icon(amenityInfo[a]!.icon, size: 16, color: _amenities.contains(a) ? AppColors.accent : AppColors.muted),
              label: Text(context.t(amenityInfo[a]!.label)),
              selected: _amenities.contains(a),
              onSelected: (on) => setState(() => on ? _amenities.add(a) : _amenities.remove(a)),
              selectedColor: AppColors.accentSoft,
              labelStyle: TextStyle(color: _amenities.contains(a) ? AppColors.accent : AppColors.ink, fontWeight: FontWeight.w600),
            ),
        ]),
        const SizedBox(height: 20),
        Text(context.t(const LText('Photo (demo: pick a sample)', 'Ảnh (demo: chọn ảnh mẫu)')), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        SizedBox(
          height: 84,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _photos.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final on = _photo == _photos[i];
              return GestureDetector(
                onTap: () => setState(() => _photo = _photos[i]),
                child: Container(
                  width: 112,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.medium + 2), border: Border.all(color: on ? AppColors.accent : Colors.transparent, width: 3)),
                  child: Stack(fit: StackFit.expand, children: [Photo('assets/images/${_photos[i]}.jpg'), if (on) const Positioned(top: 4, right: 4, child: CircleAvatar(radius: 10, backgroundColor: AppColors.accent, child: Icon(Icons.check_rounded, size: 14, color: Colors.white)))]),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 26),
        PrimaryButton(label: context.t(const LText('Submit for review', 'Gửi xét duyệt')), onPressed: _canSubmit ? _submit : null),
        const SizedBox(height: 8),
        Text(context.t(const LText('An admin checks every place before it is shown to travellers.', 'Quản trị viên kiểm tra từng địa điểm trước khi hiển thị cho du khách.')), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
      ]),
    );
  }
}
