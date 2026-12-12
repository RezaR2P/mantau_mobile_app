import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mantau/features/geofence/domain/geofence.dart';
import 'package:mantau/features/geofence/domain/geofence_geometry.dart';

// Persegi sekitar 100 m x 100 m di Bandung
const _square = [
  LatLng(-6.9000, 107.6000),
  LatLng(-6.9000, 107.6009),
  LatLng(-6.9009, 107.6009),
  LatLng(-6.9009, 107.6000),
];

void main() {
  group('Geofence poligon', () {
    final json = <String, dynamic>{
      'id': 'geo_002',
      'name': 'Rumah',
      'shape': 'polygon',
      'center': {'latitude': -6.90045, 'longitude': 107.60045},
      'radius_meters': 71,
      'polygon': [
        for (final p in _square)
          {'latitude': p.latitude, 'longitude': p.longitude},
      ],
      'type': 'both',
      'is_active': true,
      'vehicle_ids': ['vhc_001'],
    };

    test('dibaca dari API', () {
      final geofence = Geofence.fromJson(json);

      expect(geofence.shape, GeofenceShape.polygon);
      expect(geofence.isPolygon, isTrue);
      expect(geofence.polygon, _square);
      expect(geofence.radiusMeters, 71);
    });

    test('dikirim tanpa pusat dan radius', () {
      final body = Geofence.fromJson(json).toJson();

      expect(body['shape'], 'polygon');
      expect(body.containsKey('center'), isFalse);
      expect(body.containsKey('radius_meters'), isFalse);
      expect(body['polygon'], hasLength(4));
      expect((body['polygon'] as List).first,
          {'latitude': -6.9000, 'longitude': 107.6000});
    });

    test('respons tanpa shape dan polygon dianggap lingkaran', () {
      final geofence = Geofence.fromJson({...json}
        ..remove('shape')
        ..['polygon'] = null);

      expect(geofence.shape, GeofenceShape.circle);
      expect(geofence.polygon, isEmpty);
      expect(geofence.isPolygon, isFalse);
    });

    test('copyWith mempertahankan bentuk', () {
      final copy = Geofence.fromJson(json).copyWith(isActive: false);

      expect(copy.isActive, isFalse);
      expect(copy.polygon, _square);
      expect(copy.shape, GeofenceShape.polygon);
    });
  });

  group('Geometri poligon', () {
    test('luas persegi sekitar 100 m kira-kira 10.000 m2', () {
      expect(polygonAreaSqm(_square), closeTo(10000, 400));
    });

    test('kurang dari 3 titik tidak punya luas', () {
      expect(polygonAreaSqm(_square.take(2).toList()), 0);
    });

    test('sisi yang saling silang terdeteksi', () {
      // Urutan titik menyilang membentuk pita dasi
      const bowtie = [
        LatLng(-6.9000, 107.6000),
        LatLng(-6.9009, 107.6009),
        LatLng(-6.9000, 107.6009),
        LatLng(-6.9009, 107.6000),
      ];

      expect(polygonSelfIntersects(bowtie), isTrue);
      expect(polygonSelfIntersects(_square), isFalse);
    });

    test('segitiga tidak mungkin menyilang', () {
      expect(polygonSelfIntersects(_square.take(3).toList()), isFalse);
    });

    test('pesan masalah untuk tiap kasus', () {
      expect(polygonProblem(_square.take(2).toList()), contains('minimal 3'));
      expect(polygonProblem(_square), isNull);

      const bowtie = [
        LatLng(-6.9000, 107.6000),
        LatLng(-6.9009, 107.6009),
        LatLng(-6.9000, 107.6009),
        LatLng(-6.9009, 107.6000),
      ];
      expect(polygonProblem(bowtie), contains('berpotongan'));

      const tiny = [
        LatLng(-6.9000, 107.6000),
        LatLng(-6.9000, 107.60002),
        LatLng(-6.90002, 107.60001),
      ];
      expect(polygonProblem(tiny), contains('terlalu kecil'));

      expect(
        polygonProblem([_square[0], _square[0], _square[1], _square[2]]),
        contains('berurutan'),
      );
    });

    test('maksimal 50 titik', () {
      final many = [
        for (var i = 0; i < 51; i++) LatLng(-6.9 + i * 0.0001, 107.6),
      ];

      expect(polygonProblem(many), contains('Maksimal 50'));
    });

    test('format luas memakai format Indonesia', () {
      expect(formatArea(950), '950 m²');
      expect(formatArea(9500), '9.500 m²');
      expect(formatArea(25000), '2,5 ha');
      expect(formatArea(2500000), '2,50 km²');
    });
  });
}
