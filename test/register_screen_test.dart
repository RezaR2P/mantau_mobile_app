import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mantau/core/theme/app_theme.dart';
import 'package:mantau/features/auth/presentation/register_screen.dart';

void main() {
  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(theme: AppTheme.light, home: const RegisterScreen()),
    ));
  }

  Future<void> submit(WidgetTester tester) async {
    final button = find.byType(FilledButton);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
  }

  testWidgets('menampilkan validasi saat form kosong', (tester) async {
    await open(tester);
    await submit(tester);

    expect(find.text('Nama wajib diisi'), findsOneWidget);
    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
  });

  testWidgets('menolak password pendek dan konfirmasi berbeda', (tester) async {
    await open(tester);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Reza');
    await tester.enterText(fields.at(1), 'reza@email.com');
    await tester.enterText(fields.at(2), 'pendek');
    await tester.enterText(fields.at(3), 'lain');
    await submit(tester);

    expect(find.text('Password minimal 8 karakter'), findsOneWidget);
    expect(find.text('Password tidak sama'), findsOneWidget);
  });
}
