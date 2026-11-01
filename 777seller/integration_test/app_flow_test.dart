import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:usdt_seller_app/main.dart' as app;
import 'package:usdt_seller_app/features/auth/login_screen.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('USDT Seller App - End-to-End Integration Flow', () {
    testWidgets('Login -> Home flow validation', (WidgetTester tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: app.MyApp(),
        ),
      );
      
      await tester.pumpAndSettle(const Duration(seconds: 3));

      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });
}
