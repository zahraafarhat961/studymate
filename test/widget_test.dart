import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:code/main.dart';

void main() {
  testWidgets('MainScreen shows notes box, 3 mode buttons, option, generate, and result area', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Paste your lecture notes here...'), findsOneWidget);
    expect(find.text('Summary'), findsOneWidget);
    expect(find.text('Quiz'), findsOneWidget);
    expect(find.text('Cards'), findsOneWidget);
    expect(find.text('Length:'), findsOneWidget);
    expect(find.text('Short'), findsOneWidget);
    expect(find.text('Generate'), findsOneWidget);
    expect(find.text('Your result shows up here'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField),
      'Normalization reduces redundant data. A primary key uniquely identifies a row.',
    );
    await tester.tap(find.text('Generate'));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Key Points (Short)'), findsOneWidget);
    expect(find.text('• Normalization reduces redundant data'), findsOneWidget);
  });
}
