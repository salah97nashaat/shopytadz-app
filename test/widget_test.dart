import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shopytadz/core/constants/syria_data.dart';
import 'package:shopytadz/data/shopy_repository.dart';
import 'package:shopytadz/main.dart';
import 'package:shopytadz/state/app_controller.dart';

void main() {
  test('Syrian phone normalization and validation', () {
    expect(normalizeSyrianPhone('0944112233'), '+963944112233');
    expect(normalizeSyrianPhone('944112233'), '+963944112233');
    expect(normalizeSyrianPhone('+963 944 112 233'), '+963944112233');
    expect(normalizeSyrianPhone('٠٩٤٤١١٢٢٣٣'), '+963944112233');
    expect(normalizeSyrianPhone('0534112233'), isNull);
    expect(normalizeSyrianPhone('12345'), isNull);
  });

  test('SYP price formatting', () {
    expect(formatSyp(1500000), '1,500,000 ل.س');
    expect(formatSyp(0), 'السعر عند التواصل');
  });

  testWidgets('ShopyTadz app renders home screen with 6 categories', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final controller = AppController(DemoShopyRepository());
    await controller.init();

    await tester.pumpWidget(ShopyTadzApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('ShopyTadz'), findsOneWidget);
    expect(find.text('عقارات'), findsWidgets);
    expect(find.text('سيارات'), findsWidgets);
    expect(find.text('إلكترونيات وهواتف'), findsWidgets);
    expect(find.text('آلات ومعدات'), findsWidgets);
    expect(find.text('مقدمي الدروس الخاصة'), findsWidgets);
    expect(find.text('إعلانات وظائف'), findsWidgets);
  });
}
