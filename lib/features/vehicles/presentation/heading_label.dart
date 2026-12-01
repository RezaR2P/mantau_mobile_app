/// Mengubah derajat (0 = utara, searah jarum jam) menjadi nama arah
String headingLabel(double degrees) {
  const names = [
    'Utara',
    'Timur Laut',
    'Timur',
    'Tenggara',
    'Selatan',
    'Barat Daya',
    'Barat',
    'Barat Laut',
  ];
  return names[((degrees % 360) / 45).round() % names.length];
}
