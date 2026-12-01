import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klasify/models/class_item.dart';
import 'package:klasify/screens/edit_class_screen.dart';
import 'package:klasify/theme/compose_colors.dart';

const sampleClass = ClassItem(
  id: 1,
  subject: 'Algorithms',
  room: 'Lab 4',
  professor: 'Dr. Turing',
  day: 1,
  startMinutes: 600,
  endMinutes: 690,
);

Widget buildEditor(Brightness brightness) {
  return MaterialApp(
    theme: ThemeData(brightness: brightness),
    home: const EditClassScreen(classItem: sampleClass),
  );
}

void main() {
  testWidgets('editor foregrounds follow the light palette', (tester) async {
    await tester.pumpWidget(buildEditor(Brightness.light));

    final expected = ComposePalette.light.onSurface;
    expect(expected, isNot(Colors.white));

    final icon = tester.widget<Icon>(find.byIcon(Icons.arrow_back));
    expect(icon.color, expected);

    final title = tester.widget<Text>(find.text('Edit class'));
    expect(title.style?.color, expected);

    final time = tester.widget<Text>(find.text('10:00 AM'));
    expect(time.style?.color, expected);
  });

  testWidgets('editor foregrounds keep the dark look', (tester) async {
    await tester.pumpWidget(buildEditor(Brightness.dark));

    final expected = ComposePalette.dark.onSurface;
    expect(expected, Colors.white);

    final icon = tester.widget<Icon>(find.byIcon(Icons.arrow_back));
    expect(icon.color, expected);

    final title = tester.widget<Text>(find.text('Edit class'));
    expect(title.style?.color, expected);

    final time = tester.widget<Text>(find.text('10:00 AM'));
    expect(time.style?.color, expected);
  });

  test('onSurface is a readable foreground on both compose surfaces', () {
    final darkContrast = ComposePalette.dark.onSurface.computeLuminance() -
        ComposePalette.dark.surface.computeLuminance();
    final lightContrast = ComposePalette.light.surface.computeLuminance() -
        ComposePalette.light.onSurface.computeLuminance();

    expect(darkContrast, greaterThan(0.5));
    expect(lightContrast, greaterThan(0.5));
  });
}
