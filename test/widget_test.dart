import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('DayFlow test environment loads', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Text('DayFlow'),
        ),
      ),
    );

    expect(find.text('DayFlow'), findsOneWidget);
  });
}
