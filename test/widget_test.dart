import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_cast/main.dart';

void main() {
  testWidgets('App should load', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const VideoCastApp());

    // Basic check that it loads
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
