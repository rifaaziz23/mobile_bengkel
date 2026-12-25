import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:antarmuka_bengkel/main.dart';

void main() {
  testWidgets('required service fields show validation errors', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.ensureVisible(find.text('Tambah'));
    await tester.tap(find.text('Tambah'));
    await tester.pump();

    expect(find.text('Nama layanan wajib diisi'), findsOneWidget);
    expect(find.text('Pilih jenis layanan'), findsOneWidget);
    expect(find.text('Estimasi biaya wajib diisi'), findsOneWidget);
  });

  testWidgets(
    'price validation accepts a valid range and rejects reversed ranges',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.ensureVisible(find.text('Tambah'));

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Masukkan nama layanan'),
        'Servis Rantai',
      );
      await tester.ensureVisible(find.byType(DropdownButtonFormField<String>));
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Servis Rem').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Contoh: Rp 50.000 - Rp 150.000'),
        'Rp 150.000 - Rp 50.000',
      );
      await tester.ensureVisible(find.text('Tambah'));
      await tester.tap(find.text('Tambah'));
      await tester.pump();
      expect(
        find.text('Biaya minimum tidak boleh melebihi biaya maksimum'),
        findsOneWidget,
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Contoh: Rp 50.000 - Rp 150.000'),
        'Rp 50.000 - Rp 150.000',
      );
      await tester.tap(find.text('Tambah'));
      await tester.pump();
      expect(find.text('Data layanan berhasil ditambahkan.'), findsOneWidget);
    },
  );
}
