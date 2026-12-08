import 'package:flutter_test/flutter_test.dart';
import 'package:unipass_student_market/main.dart';

void main() {
  testWidgets('UniPassApp renders login screen when unauthenticated',
      (WidgetTester tester) async {
    await tester.pumpWidget(const UniPassApp());
    expect(find.text('UniPass Market'), findsOneWidget);
  });
}
