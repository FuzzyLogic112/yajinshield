import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yajinshield/main.dart';

void main() {
  testWidgets('YajinShieldApp renders home shell with mode switcher',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      const ProviderScope(
        child: YajinShieldApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('押金盾'), findsOneWidget);
    expect(find.text('入住交接'), findsOneWidget);
    expect(find.text('退房对比'), findsOneWidget);
    expect(find.text('房源与租约信息'), findsOneWidget);
  });
}
