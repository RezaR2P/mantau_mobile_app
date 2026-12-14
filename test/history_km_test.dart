import 'package:flutter_test/flutter_test.dart';
import 'package:mantau/features/history/presentation/history_format.dart';

void main() {
  test('jarak memakai koma desimal dan satu angka di belakang koma', () {
    expect(formatKm(12.34), '12,3');
    expect(formatKm(0), '0,0');
    expect(formatKm(105.06), '105,1');
  });
}
