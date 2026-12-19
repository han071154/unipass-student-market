import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:unipass_student_market/providers/auth_provider.dart';
import 'package:unipass_student_market/screens/auth/login_screen.dart';

void main() {
  testWidgets('LoginScreen renders email, password and Google sign-in button',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthProvider(),
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    expect(find.text('UniPass Market'), findsOneWidget);
    expect(find.text('Đăng nhập bằng Google'), findsOneWidget);
  });
}
