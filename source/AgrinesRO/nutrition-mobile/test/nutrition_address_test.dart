import 'package:agrinesro_nutrition/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('normalizes an HTTPS AgrinesRO origin to its nutrition form', () {
    expect(
      nutritionAddress('https://farm.example')?.toString(),
      'https://farm.example/nutrition/',
    );
    expect(
      nutritionAddress('https://farm.example:8443/nutrition/')?.port,
      8443,
    );
  });

  test('climate uses the same HTTPS origin and rejects other paths', () {
    expect(climateAddress('https://farm.example:8443/nutrition/')?.toString(),
        'https://farm.example:8443/climate');
    expect(nutritionAddress('https://farm.example/climate')?.path, '/nutrition/');
    expect(climateAddress('http://farm.example'), isNull);
    expect(climateAddress('https://farm.example/settings'), isNull);
  });

  test('soil uses same approved HTTPS service', () {
    expect(soilAddress('https://farm.example:8443/climate')?.path, '/soil');
    expect(nutritionAddress('https://farm.example/soil')?.path, '/nutrition/');
    expect(soilAddress('http://farm.example'), isNull);
  });
  test('rejects cleartext, credentials and out-of-scope paths', () {
    expect(nutritionAddress('http://farm.example'), isNull);
    expect(nutritionAddress('https://name:secret@farm.example'), isNull);
    expect(nutritionAddress('https://farm.example/settings'), isNull);
  });
  test('navigation stays on the configured HTTPS origin without credentials', () {
    final origin = nutritionAddress('https://farm.example:8443')!;
    expect(isNutritionOrigin(origin, 'https://farm.example:8443/nutrition/'), isTrue);
    expect(isNutritionOrigin(origin, 'https://farm.example/nutrition/'), isFalse);
    expect(isNutritionOrigin(origin, 'http://farm.example:8443/nutrition/'), isFalse);
    expect(isNutritionOrigin(origin, 'https://other.example:8443/nutrition/'), isFalse);
    expect(isNutritionOrigin(origin, 'https://name@farm.example:8443/nutrition/'), isFalse);
  });
  testWidgets('compact bilingual navigation retains the address and does not overflow', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const NutritionApp());
    await tester.pumpAndSettle();
    expect(find.text('تغذیه'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'https://farm.example');
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('Nutrition'), findsOneWidget);
    expect(find.text('Climate'), findsOneWidget);
    expect(find.text('Soil analysis'), findsOneWidget);
    expect(find.text('https://farm.example'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('Nutrition'))), TextDirection.ltr);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('فارسی'));
    await tester.pumpAndSettle();
    expect(find.text('https://farm.example'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('تغذیه'))), TextDirection.rtl);
    expect(tester.takeException(), isNull);
  });
}
