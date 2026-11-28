import 'package:agrinesro_nutrition/main.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
