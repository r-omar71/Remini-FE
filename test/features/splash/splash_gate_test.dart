import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/features/splash/view/splash_gate.dart';
import 'package:remini/features/splash/widgets/splash_logo_painter.dart';

Widget _app(Future<SplashArt> Function() loadArt) => MaterialApp(
  home: const Scaffold(body: Text('first screen')),
  builder: (context, child) => SplashGate(loadArt: loadArt, child: child!),
);

ColoredBox? _cover(WidgetTester tester) => tester
    .widgetList<ColoredBox>(find.byType(ColoredBox))
    .where((b) => b.color == SplashGate.background)
    .firstOrNull;

void main() {
  testWidgets('covers the first screen while the animation loads', (
    tester,
  ) async {
    final pending = Completer<SplashArt>();
    await tester.pumpWidget(_app(() => pending.future));

    expect(_cover(tester), isNotNull);
    expect(find.text('first screen'), findsOneWidget);
  });

  testWidgets('steps aside when the animation cannot load', (tester) async {
    await tester.pumpWidget(_app(() async => throw StateError('no shader')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isA<StateError>());
    expect(_cover(tester), isNull);
    expect(find.text('first screen'), findsOneWidget);
  });
}
