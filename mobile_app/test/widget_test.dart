import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/main.dart';

void main() {
  testWidgets('Diya app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const DiyaApp());
    await tester.pumpAndSettle();
  });
}
