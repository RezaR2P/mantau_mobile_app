import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

// Perhitungan ini meniru backend (src/utils/geo.js) supaya aplikasi bisa
// memberi tahu masalah area sebelum dikirim. Server tetap memeriksa ulang.

const _metersPerDegree = 111320.0;
const minPolygonAreaSqm = 100.0;
const minPolygonPoints = 3;
const maxPolygonPoints = 50;

typedef _Flat = ({double x, double y});

LatLng meanPoint(List<LatLng> points) => LatLng(
      points.fold<double>(0, (sum, p) => sum + p.latitude) / points.length,
      points.fold<double>(0, (sum, p) => sum + p.longitude) / points.length,
    );

List<_Flat> _flatten(List<LatLng> points) {
  final origin = meanPoint(points);
  final scale = math.cos(origin.latitude * math.pi / 180) * _metersPerDegree;
  return [
    for (final p in points)
      (
        x: (p.longitude - origin.longitude) * scale,
        y: (p.latitude - origin.latitude) * _metersPerDegree,
      ),
  ];
}

/// Luas dalam meter persegi (rumus shoelace pada bidang datar lokal)
double polygonAreaSqm(List<LatLng> points) {
  if (points.length < 3) return 0;
  final flat = _flatten(points);
  var sum = 0.0;
  for (var i = 0; i < flat.length; i++) {
    final a = flat[i];
    final b = flat[(i + 1) % flat.length];
    sum += a.x * b.y - b.x * a.y;
  }
  return (sum / 2).abs();
}

int _orientation(_Flat a, _Flat b, _Flat c) {
  final value = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x);
  if (value.abs() < 1e-9) return 0;
  return value > 0 ? 1 : -1;
}

bool _onSegment(_Flat a, _Flat b, _Flat c) =>
    c.x <= math.max(a.x, b.x) + 1e-9 &&
    c.x >= math.min(a.x, b.x) - 1e-9 &&
    c.y <= math.max(a.y, b.y) + 1e-9 &&
    c.y >= math.min(a.y, b.y) - 1e-9;

bool _segmentsIntersect(_Flat p1, _Flat p2, _Flat p3, _Flat p4) {
  final o1 = _orientation(p1, p2, p3);
  final o2 = _orientation(p1, p2, p4);
  final o3 = _orientation(p3, p4, p1);
  final o4 = _orientation(p3, p4, p2);

  if (o1 != o2 && o3 != o4) return true;
  if (o1 == 0 && _onSegment(p1, p2, p3)) return true;
  if (o2 == 0 && _onSegment(p1, p2, p4)) return true;
  if (o3 == 0 && _onSegment(p3, p4, p1)) return true;
  if (o4 == 0 && _onSegment(p3, p4, p2)) return true;
  return false;
}

/// Benar jika ada dua sisi yang tidak bersebelahan saling memotong
bool polygonSelfIntersects(List<LatLng> points) {
  if (points.length < 4) return false;
  final flat = _flatten(points);
  final n = flat.length;
  for (var i = 0; i < n; i++) {
    for (var j = i + 1; j < n; j++) {
      final adjacent = j == i + 1 || (i == 0 && j == n - 1);
      if (adjacent) continue;
      if (_segmentsIntersect(
          flat[i], flat[(i + 1) % n], flat[j], flat[(j + 1) % n])) {
        return true;
      }
    }
  }
  return false;
}

/// Pesan masalah pada area yang digambar, atau null jika siap disimpan
String? polygonProblem(List<LatLng> points) {
  if (points.length < minPolygonPoints) {
    return 'Tambahkan minimal $minPolygonPoints titik';
  }
  if (points.length > maxPolygonPoints) {
    return 'Maksimal $maxPolygonPoints titik';
  }
  for (var i = 0; i < points.length; i++) {
    if (points[i] == points[(i + 1) % points.length]) {
      return 'Dua titik berurutan tidak boleh sama';
    }
  }
  if (polygonSelfIntersects(points)) {
    return 'Sisi area tidak boleh saling berpotongan';
  }
  if (polygonAreaSqm(points) < minPolygonAreaSqm) {
    return 'Area terlalu kecil (minimal ${minPolygonAreaSqm.round()} m²)';
  }
  return null;
}

String _grouped(int value) => value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );

/// Luas dalam satuan yang enak dibaca, format Indonesia (koma desimal)
String formatArea(double sqm) {
  if (sqm < 10000) return '${_grouped(sqm.round())} m²';
  if (sqm < 1000000) {
    return '${(sqm / 10000).toStringAsFixed(1).replaceAll('.', ',')} ha';
  }
  return '${(sqm / 1000000).toStringAsFixed(2).replaceAll('.', ',')} km²';
}
