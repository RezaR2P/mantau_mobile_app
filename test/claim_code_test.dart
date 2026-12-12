import 'package:flutter_test/flutter_test.dart';
import 'package:mantau/features/devices/domain/claim_code.dart';

const _key = 'abcDEF0123456789_-abcDEF0123456789';

void main() {
  test('membaca kode klaim yang valid', () {
    final code = parseClaimCode('mantau://claim?serial=MNT-002&key=$_key');

    expect(code, isNotNull);
    expect(code!.serial, 'MNT-002');
    expect(code.key, _key);
  });

  test('spasi di ujung teks diabaikan', () {
    expect(parseClaimCode('  mantau://claim?serial=MNT-002&key=$_key\n'),
        isNotNull);
  });

  test('menolak teks yang bukan kode klaim Mantau', () {
    expect(parseClaimCode(null), isNull);
    expect(parseClaimCode(''), isNull);
    expect(parseClaimCode('https://ezaa.me'), isNull);
    expect(parseClaimCode('mantau://lain?serial=MNT-002&key=$_key'), isNull);
    expect(parseClaimCode('mantau://claim?serial=MNT-002'), isNull);
    expect(parseClaimCode('mantau://claim?key=$_key'), isNull);
  });

  test('menolak serial dan kunci di luar batas', () {
    expect(parseClaimCode('mantau://claim?serial=MN&key=$_key'), isNull);
    expect(parseClaimCode('mantau://claim?serial=MNT%20002&key=$_key'), isNull);
    expect(parseClaimCode('mantau://claim?serial=MNT-002&key=pendek'), isNull);
    expect(
      parseClaimCode('mantau://claim?serial=MNT-002&key=${'a' * 201}'),
      isNull,
    );
  });

  test('kunci tidak ikut tercetak', () {
    final code = parseClaimCode('mantau://claim?serial=MNT-002&key=$_key')!;

    expect(code.toString(), isNot(contains(_key)));
    expect(code.toString(), contains('MNT-002'));
  });
}
