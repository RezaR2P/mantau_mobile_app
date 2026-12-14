const _wibOffset = Duration(hours: 7);
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];
const _weekdays = [
  'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu',
];

/// Tanggal hari ini di WIB, sama dengan cara server menghitung hari
DateTime wibToday([DateTime? now]) {
  final wib = (now ?? DateTime.now()).toUtc().add(_wibOffset);
  return DateTime.utc(wib.year, wib.month, wib.day);
}

/// Bentuk yang diminta API, misalnya 2026-12-05
String toApiDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Misalnya Sabtu, 5 Des 2026
String formatDate(DateTime date) =>
    '${_weekdays[date.weekday - 1]}, ${date.day} ${_months[date.month - 1]} ${date.year}';

/// Jam dalam WIB, misalnya 08.05
String formatClock(DateTime time) {
  final wib = time.toUtc().add(_wibOffset);
  return '${wib.hour.toString().padLeft(2, '0')}.'
      '${wib.minute.toString().padLeft(2, '0')}';
}

/// Misalnya 45 mnt atau 1 j 23 mnt
String formatDuration(int minutes) {
  if (minutes < 60) return '$minutes mnt';
  final rest = minutes % 60;
  return rest == 0 ? '${minutes ~/ 60} j' : '${minutes ~/ 60} j $rest mnt';
}

/// Misalnya 12,3 (koma desimal, satu angka di belakang koma)
String formatKm(double km) => km.toStringAsFixed(1).replaceAll('.', ',');
