/// Satu bingkai Server-Sent Events.
class SseMessage {
  const SseMessage({required this.event, required this.data});

  /// Nama event; `message` jika server tidak menuliskannya
  final String event;
  final String data;

  @override
  String toString() => 'SseMessage($event, $data)';
}

/// Mengubah potongan teks dari stream HTTP menjadi bingkai SSE.
///
/// Potongan boleh terpotong di tengah baris, memakai `\n`, `\r\n`, atau `\r`.
/// Komentar (`: ping`), `id`, dan `retry` diabaikan.
Stream<SseMessage> parseSse(Stream<String> chunks) async* {
  var buffer = '';
  var event = '';
  final data = <String>[];

  SseMessage? finishMessage() {
    final hasData = data.isNotEmpty;
    final message = hasData
        ? SseMessage(
            event: event.isEmpty ? 'message' : event,
            data: data.join('\n'),
          )
        : null;
    event = '';
    data.clear();
    return message;
  }

  await for (final chunk in chunks) {
    buffer += chunk;

    while (true) {
      final end = _lineEnd(buffer);
      if (end == null) break;

      final line = buffer.substring(0, end.start);
      buffer = buffer.substring(end.next);

      if (line.isEmpty) {
        final message = finishMessage();
        if (message != null) yield message;
        continue;
      }
      if (line.startsWith(':')) continue;

      final colon = line.indexOf(':');
      final field = colon < 0 ? line : line.substring(0, colon);
      var value = colon < 0 ? '' : line.substring(colon + 1);
      if (value.startsWith(' ')) value = value.substring(1);

      switch (field) {
        case 'event':
          event = value;
        case 'data':
          data.add(value);
      }
    }
  }
}

/// Posisi akhir baris pertama pada [buffer], atau null jika belum lengkap.
/// `\r` di ujung buffer ditunda karena bisa menjadi bagian dari `\r\n`.
({int start, int next})? _lineEnd(String buffer) {
  for (var i = 0; i < buffer.length; i++) {
    final unit = buffer.codeUnitAt(i);
    if (unit == 0x0A) return (start: i, next: i + 1);
    if (unit == 0x0D) {
      if (i + 1 >= buffer.length) return null;
      final next = buffer.codeUnitAt(i + 1) == 0x0A ? i + 2 : i + 1;
      return (start: i, next: next);
    }
  }
  return null;
}
