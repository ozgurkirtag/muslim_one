import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_one/screens/qibla/qibla_screen.dart';

void main() {
  for (final entry in const [
    (0.0, Offset(0, -1)),
    (90.0, Offset(-1, 0)),
    (180.0, Offset(0, 1)),
    (270.0, Offset(1, 0)),
  ]) {
    testWidgets('Kaaba and arrow stay on the same ray at ${entry.$1}°', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(child: QiblaDial(bearing: 0, heading: entry.$1)),
        ),
      );
      final origin = tester.getCenter(find.byType(QiblaDial));
      final arrow =
          tester.getCenter(find.byIcon(Icons.navigation_rounded)) - origin;
      final kaaba = tester.getCenter(find.text('🕋')) - origin;
      expect(kaaba.distance, greaterThan(arrow.distance));
      for (final marker in [
        arrow,
        kaaba,
        tester.getCenter(find.text('N')) - origin,
      ]) {
        expect((marker / marker.distance - entry.$2).distance, lessThan(0.001));
      }
    });
  }
}
