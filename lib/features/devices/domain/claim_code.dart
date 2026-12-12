/// Isi QR klaim perangkat: mantau://claim?serial=MNT-002&key=...
/// Format dan batasnya sama dengan skrip provisioning di backend.
class ClaimCode {
  const ClaimCode({required this.serial, required this.key});

  final String serial;
  final String key;

  /// Kunci perangkat adalah rahasia; jangan sampai ikut tercetak ke log
  @override
  String toString() => 'ClaimCode(serial: $serial, key: ***)';
}

final _serialPattern = RegExp(r'^[A-Za-z0-9-]{3,50}$');
final _keyPattern = RegExp(r'^[A-Za-z0-9_-]{16,200}$');

/// Null jika teks bukan kode klaim Mantau yang valid
ClaimCode? parseClaimCode(String? raw) {
  if (raw == null) return null;

  final uri = Uri.tryParse(raw.trim());
  if (uri == null || uri.scheme != 'mantau' || uri.host != 'claim') return null;

  final serial = uri.queryParameters['serial'] ?? '';
  final key = uri.queryParameters['key'] ?? '';
  if (!_serialPattern.hasMatch(serial) || !_keyPattern.hasMatch(key)) {
    return null;
  }
  return ClaimCode(serial: serial, key: key);
}
