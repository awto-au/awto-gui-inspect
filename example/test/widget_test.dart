// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:awto_gui_inspect_example/main.dart';

void main() {
  testWidgets('Hardware test panel smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Verify that the app title is present.
    expect(find.text('Hardware Test Panel'), findsOneWidget);

    // Verify that hardware control sections are present.
    expect(find.text('Rabbit'), findsOneWidget);
    expect(find.text('Lion'), findsOneWidget);
    expect(find.text('Z Control'), findsOneWidget);
  });
}
