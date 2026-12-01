import 'package:flutter_test/flutter_test.dart';
import 'package:mantau/features/vehicles/presentation/heading_label.dart';

void main() {
  test('mengubah derajat menjadi nama arah', () {
    expect(headingLabel(0), 'Utara');
    expect(headingLabel(27), 'Timur Laut');
    expect(headingLabel(180), 'Selatan');
    expect(headingLabel(350), 'Utara');
  });
}
