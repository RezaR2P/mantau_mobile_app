import 'package:flutter_test/flutter_test.dart';
import 'package:mantau/core/realtime/sse_parser.dart';

Future<List<SseMessage>> parse(List<String> chunks) =>
    parseSse(Stream.fromIterable(chunks)).toList();

void main() {
  test('membaca satu bingkai lengkap', () async {
    final messages = await parse(['event: ready\ndata: {"a":1}\n\n']);

    expect(messages, hasLength(1));
    expect(messages.single.event, 'ready');
    expect(messages.single.data, '{"a":1}');
  });

  test('bingkai yang terpotong di mana saja tetap utuh', () async {
    const text = 'event: vehicle.updated\ndata: {"x":"y"}\n\n';
    for (var cut = 1; cut < text.length; cut++) {
      final messages = await parse([text.substring(0, cut), text.substring(cut)]);
      expect(messages, hasLength(1), reason: 'dipotong di $cut');
      expect(messages.single.event, 'vehicle.updated');
      expect(messages.single.data, '{"x":"y"}');
    }
  });

  test('komentar ping dan retry diabaikan', () async {
    final messages = await parse([
      'retry: 5000\n\n: ping\n\nevent: ready\ndata: {}\n\n: ping\n\n',
    ]);

    expect(messages, hasLength(1));
    expect(messages.single.event, 'ready');
  });

  test('beberapa bingkai dalam satu potongan', () async {
    final messages = await parse([
      'event: a\ndata: 1\n\nevent: b\ndata: 2\n\n',
    ]);

    expect(messages.map((m) => m.event), ['a', 'b']);
    expect(messages.map((m) => m.data), ['1', '2']);
  });

  test('akhir baris CRLF dan CR', () async {
    final messages = await parse(['event: a\r\ndata: 1\r\n\r\nevent: b\rdata: 2\r\r: selesai\n']);

    expect(messages.map((m) => m.event), ['a', 'b']);
  });

  test('CRLF yang terbelah di antara dua potongan', () async {
    final messages = await parse(['event: a\r', '\ndata: 1\r', '\n\r', '\n']);

    expect(messages, hasLength(1));
    expect(messages.single.data, '1');
  });

  test('beberapa baris data digabung dengan baris baru', () async {
    final messages = await parse(['data: satu\ndata: dua\n\n']);

    expect(messages.single.event, 'message');
    expect(messages.single.data, 'satu\ndua');
  });

  test('bingkai tanpa data tidak dikirim', () async {
    final messages = await parse(['event: kosong\n\n']);

    expect(messages, isEmpty);
  });

  test('bingkai yang belum selesai tidak dikirim', () async {
    final messages = await parse(['event: a\ndata: 1\n']);

    expect(messages, isEmpty);
  });

  test('teks Indonesia dan tanda baca tetap utuh', () async {
    final messages = await parse(['data: {"m":"Masuk ke Rumah: ok"}\n\n']);

    expect(messages.single.data, '{"m":"Masuk ke Rumah: ok"}');
  });
}
