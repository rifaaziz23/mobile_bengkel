import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:antarmuka_bengkel/main.dart';

Future<void> _tapAdd(WidgetTester tester) async {
  // Let any focus-driven scroll animations finish before positioning the button.
  await tester.pumpAndSettle();
  final addButton = find.byKey(const Key('add_service_button'));
  await tester.ensureVisible(addButton);
  await tester.tap(addButton);
  await tester.pump();
}

void main() {
  testWidgets('required service fields show validation errors', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await _tapAdd(tester);

    expect(find.text('Nama layanan wajib diisi'), findsOneWidget);
    expect(find.text('Pilih jenis layanan').last, findsOneWidget);
    expect(find.text('Estimasi biaya wajib diisi'), findsOneWidget);
  });

  testWidgets(
    'price validation accepts a valid range and rejects reversed ranges',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MyApp());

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
      await _tapAdd(tester);
      expect(
        find.text('Biaya minimum tidak boleh melebihi biaya maksimum'),
        findsOneWidget,
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Contoh: Rp 50.000 - Rp 150.000'),
        'Rp 50.000 - Rp 150.000',
      );
      await _tapAdd(tester);
      expect(find.text('Data layanan berhasil ditambahkan.'), findsOneWidget);
    },
  );

  testWidgets('photo picker opens source selection sheet', (tester) async {
    await tester.pumpWidget(const MyApp());
    final hint = find.text('Ketuk untuk memilih foto layanan');
    await tester.ensureVisible(hint);
    await tester.tap(hint);
    await tester.pumpAndSettle();

    expect(find.text('Pilih sumber foto'), findsOneWidget);
    expect(find.text('Dari Galeri'), findsOneWidget);
  });
}
