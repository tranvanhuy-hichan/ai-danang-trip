import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/merchant_store.dart';
import '../../data/poi_utils.dart';
import '../../shared/lang.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/map_tiles.dart';
import '../../shared/widgets/photo.dart';
import '../../shared/widgets/poi_card.dart' show PhotoTag;

/// Đăng ký địa điểm mới (F09). Thanh "độ đầy đủ hồ sơ" khuyến khích điền đủ thông tin trước khi gửi duyệt.
class PlaceFormScreen extends ConsumerStatefulWidget {
  const PlaceFormScreen({super.key, this.existing});
  final MerchantPlace? existing; // có -> sửa, không -> thêm mới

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
  final _photos = <String>[]; // URL Cloudinary, ảnh đầu là ảnh bìa
  double _lat = 16.0544;
  double _lng = 108.2200;
  int _uploading = 0;
  bool _saving = false;
  static const _maxPhotos = 6;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    if (p == null) return;
    _name.text = p.name;
    _address.text = p.address;
    _desc.text = p.description;
    _type = p.type;
    _price = p.priceLevel;
    _open = _parse(p.open);
    _close = _parse(p.close);
    _amenities.addAll(p.amenities);
    _photos.addAll(p.photos);
    if (p.lat != null) _lat = p.lat!;
    if (p.lng != null) _lng = p.lng!;
  }

  TimeOfDay _parse(String hhmm) {
    final parts = hhmm.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }
  static const _types = [
    ('restaurant', LText('Restaurant', 'Nhà hàng')),
    ('cafe', LText('Cafe', 'Quán cà phê')),
    ('attraction', LText('Attraction', 'Điểm tham quan')),
    ('craft_village', LText('Craft village', 'Làng nghề')),
    ('hotel', LText('Hotel', 'Khách sạn')),
    ('spa', LText('Spa', 'Spa')),
    ('shopping', LText('Shopping', 'Mua sắm')),
    ('beach', LText('Beach', 'Biển')),
    ('temple', LText('Temple', 'Chùa / Đền')),
    ('museum', LText('Museum', 'Bảo tàng')),
    ('market', LText('Market', 'Chợ')),
    ('activity', LText('Activity', 'Hoạt động')),
    ('other', LText('Other', 'Khác')),
  ];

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
    if (_photos.isNotEmpty) done++;
    if (_amenities.isNotEmpty) done++;
    done++; // loại + giờ luôn có
    return done / 6;
  }

  bool get _canSubmit => _name.text.trim().length >= 3 && _address.text.trim().isNotEmpty && _photos.isNotEmpty && _uploading == 0 && !_saving;

  Future<void> _pickTime(bool open) async {
    final t = await showTimePicker(context: context, initialTime: open ? _open : _close);
    if (t != null) setState(() => open ? _open = t : _close = t);
  }

  void _toast(LText text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t(text))));

  Future<void> _addPhotos() async {
    final room = _maxPhotos - _photos.length - _uploading;
    if (room <= 0) return;
    final picked = await ImagePicker().pickMultiImage(limit: room, maxWidth: 1600, imageQuality: 85);
    if (picked.isEmpty) return;
    final api = ref.read(placesApiProvider);
    for (final file in picked.take(room)) {
      setState(() => _uploading++);
      try {
        final url = await api.uploadPhoto(file);
        if (mounted) setState(() => _photos.add(url));
      } catch (_) {
        if (mounted) _toast(const LText('Could not upload a photo. Try again.', 'Không tải được một ảnh. Hãy thử lại.'));
      } finally {
        if (mounted) setState(() => _uploading--);
      }
    }
  }

  Future<void> _submit({bool submit = true}) async {
    final old = widget.existing;
    final place = MerchantPlace(
      id: old?.id,
      name: _name.text.trim(),
      type: _type,
      address: _address.text.trim(),
      description: _desc.text.trim().isEmpty ? _name.text.trim() : _desc.text.trim(),
      photos: List.of(_photos),
      open: _fmt(_open),
      close: _fmt(_close),
      priceLevel: _price,
      amenities: _amenities,
      lat: _lat,
      lng: _lng,
    );
    setState(() => _saving = true);
    try {
      if (ref.read(authProvider).isMerchant) {
        await ref.read(merchantPlacesProvider.notifier).save(place, submit: submit);
      } else {
        await ref.read(placesApiProvider).save(place, submit: submit);
      }
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final text = !submit
          ? const LText('Saved as draft', 'Đã lưu bản nháp')
          : (old == null ? const LText('Submitted for review', 'Đã gửi xét duyệt') : const LText('Saved', 'Đã lưu thay đổi'));
      context.pop(true);
      messenger.showSnackBar(SnackBar(content: Text(text.of(context.lang))));
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        _toast(const LText('Could not save. Check your connection and try again.', 'Không lưu được. Kiểm tra kết nối rồi thử lại.'));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pct = _completeness;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => context.pop()),
        title: Text(context.t(widget.existing == null ? const LText('Add a place', 'Thêm địa điểm') : const LText('Edit place', 'Sửa địa điểm'))),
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
        Text('${context.t(const LText('Pin on map', 'Ghim vị trí trên bản đồ'))} (${_lat.toStringAsFixed(4)}, ${_lng.toStringAsFixed(4)})', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        SizedBox(
          height: 160,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.medium),
            child: FlutterMap(
              options: MapOptions(
                initialCenter: LatLng(_lat, _lng),
                initialZoom: 14,
                onTap: (_, pt) => setState(() {
                  _lat = pt.latitude;
                  _lng = pt.longitude;
                }),
              ),
              children: [
                osmTileLayer(),
                MarkerLayer(markers: [Marker(point: LatLng(_lat, _lng), width: 36, height: 36, child: const Icon(Icons.location_on_rounded, color: AppColors.accent, size: 36))]),
              ],
            ),
          ),
        ),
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
        Text('${context.t(const LText('Photos', 'Ảnh'))} (${_photos.length}/$_maxPhotos) · ${context.t(const LText('first photo is the cover', 'ảnh đầu là ảnh bìa'))}', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        SizedBox(
          height: 96,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (var i = 0; i < _photos.length; i++)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: SizedBox(
                  width: 112,
                  child: Stack(fit: StackFit.expand, children: [
                    Photo(_photos[i], thumbnailWidth: 112),
                    if (i == 0) Positioned(left: 4, bottom: 4, child: PhotoTag(context.t(const LText('Cover', 'Bìa')))),
                    Positioned(top: 2, right: 2, child: InkWell(onTap: () => setState(() => _photos.removeAt(i)), child: const CircleAvatar(radius: 11, backgroundColor: Colors.black54, child: Icon(Icons.close_rounded, size: 14, color: Colors.white)))),
                  ]),
                ),
              ),
            for (var i = 0; i < _uploading; i++)
              const Padding(padding: EdgeInsets.only(right: 8), child: SizedBox(width: 112, child: DecoratedBox(decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.all(Radius.circular(AppRadius.medium))), child: Center(child: CircularProgressIndicator(strokeWidth: 2.5))))),
            if (_photos.length + _uploading < _maxPhotos)
              InkWell(
                onTap: _addPhotos,
                borderRadius: BorderRadius.circular(AppRadius.medium),
                child: Container(width: 112, decoration: BoxDecoration(border: Border.all(color: AppColors.line, width: 1.5), borderRadius: BorderRadius.circular(AppRadius.medium)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.add_photo_alternate_outlined, color: AppColors.accent), const SizedBox(height: 4), Text(context.t(const LText('Add photo', 'Thêm ảnh')), style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w600, fontSize: 12.5))])),
              ),
          ]),
        ),
        const SizedBox(height: 26),
        PrimaryButton(label: context.t(widget.existing == null ? const LText('Submit for review', 'Gửi xét duyệt') : const LText('Save changes', 'Lưu thay đổi')), onPressed: _canSubmit ? () => _submit(submit: true) : null),
        if (widget.existing == null) ...[
          const SizedBox(height: 8),
          OutlinedButton(onPressed: _canSubmit ? () => _submit(submit: false) : null, child: Text(context.t(const LText('Save as draft', 'Lưu bản nháp')))),
        ],
        const SizedBox(height: 8),
        Text(context.t(const LText('An admin checks every place before it is shown to travellers.', 'Quản trị viên kiểm tra từng địa điểm trước khi hiển thị cho du khách.')), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
      ]),
    );
  }
}
