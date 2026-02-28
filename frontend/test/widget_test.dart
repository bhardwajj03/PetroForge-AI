import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/main.dart';

void main() {
  testWidgets('App starts', (WidgetTester tester) async {
    await tester.pumpWidget(const ExpenseSnapApp());
    expect(find.text('ExpenseSnap'), findsOneWidget);
  });
}
