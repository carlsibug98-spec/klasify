import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klasify/screens/auth/login_screen.dart';
import 'package:klasify/screens/auth/signup_screen.dart';

Widget _host(String routeName, Widget screen) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).pushNamed(routeName),
            child: Text('Open $routeName'),
          ),
        ),
      ),
    ),
    routes: {routeName: (_) => screen},
  );
}

void main() {
  testWidgets('sign in has a full-size back button that returns', (tester) async {
    await tester.pumpWidget(_host('/login', const LoginScreen()));
    await tester.tap(find.text('Open /login'));
    await tester.pumpAndSettle();

    final back = find.byKey(const Key('login_back_button'));
    expect(back, findsOneWidget);
    final size = tester.getSize(back);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));

    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.text('Open /login'), findsOneWidget);
    expect(find.text('Welcome back'), findsNothing);
  });

  testWidgets('sign up has a full-size back button that returns', (tester) async {
    await tester.pumpWidget(_host('/signup', const SignupScreen()));
    await tester.tap(find.text('Open /signup'));
    await tester.pumpAndSettle();

    final back = find.byKey(const Key('signup_back_button'));
    expect(back, findsOneWidget);
    final size = tester.getSize(back);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));

    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.text('Open /signup'), findsOneWidget);
    expect(find.text('Create account'), findsNothing);
  });
}
