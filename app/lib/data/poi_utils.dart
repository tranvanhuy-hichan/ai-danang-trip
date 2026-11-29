import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../shared/lang.dart';
import '../shared/models/itinerary.dart';
import '../shared/models/poi.dart';

/// Đang mở cửa vào thời điểm [now] không (theo giờ mở cửa của địa điểm).
bool isOpenAt(Poi p, DateTime now) {
  final weekly = p.weeklyHours;
  if (weekly != null) {
    final local = now.toUtc().add(const Duration(hours: 7));
    final day = local.weekday % 7;
    final minute = local.hour * 60 + local.minute;
    final today = weekly[day];
    if (today != null) {
      final opens = Poi.minutes(today.$1);
      final closes = Poi.minutes(today.$2);
      if (minute >= opens && (opens >= closes || minute < closes || closes == 1439)) return true;
    }
    final yesterday = weekly[(day + 6) % 7];
    return yesterday != null && Poi.minutes(yesterday.$1) >= Poi.minutes(yesterday.$2) &&
        minute < Poi.minutes(yesterday.$2);
  }
  final open = p.openMinutes, close = p.closeMinutes;
  if (open == null || close == null) return true;
  final m = now.hour * 60 + now.minute;
  return m >= open && m < close;
}

class AmenityInfo {
  const AmenityInfo(this.icon, this.label);
  final IconData icon;
  final LText label;
}

const amenityInfo = <String, AmenityInfo>{
  'wc': AmenityInfo(Icons.wc_rounded, LText('Toilets', 'Nhà vệ sinh')),
  'parking': AmenityInfo(Icons.local_parking_rounded, LText('Parking', 'Bãi đỗ xe')),
  'aircon': AmenityInfo(Icons.ac_unit_rounded, LText('Air-con', 'Máy lạnh')),
  'kid_chair': AmenityInfo(Icons.chair_alt_rounded, LText('Kid chairs', 'Ghế trẻ em')),
  'stroller_ok': AmenityInfo(Icons.stroller_rounded, LText('Stroller friendly', 'Dễ đi xe đẩy')),
  'wheelchair': AmenityInfo(Icons.accessible_rounded, LText('Wheelchair access', 'Lối xe lăn')),
  'elevator': AmenityInfo(Icons.elevator_rounded, LText('Elevator', 'Thang máy')),
  'wifi': AmenityInfo(Icons.wifi_rounded, LText('Wi-Fi', 'Wi-Fi')),
};

IconData iconForType(String type) => switch (type) {
      'restaurant' => Icons.restaurant_rounded,
      'cafe' => Icons.local_cafe_rounded,
      'beach' => Icons.beach_access_rounded,
      'temple' => Icons.temple_buddhist_rounded,
      'museum' => Icons.museum_rounded,
      'market' => Icons.storefront_rounded,
      _ => Icons.place_rounded,
    };

IconData weatherIcon(Weather w) => w.rainy ? Icons.umbrella_rounded : (w.rainChance >= 25 ? Icons.wb_cloudy_rounded : Icons.wb_sunny_rounded);
Color weatherColor(Weather w) => w.rainy ? AppColors.accent : (w.rainChance >= 25 ? AppColors.muted : AppColors.star);
