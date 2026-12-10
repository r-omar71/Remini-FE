import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/core/widgets/app_reveal.dart';
import 'package:remini/core/widgets/fade_slide_in.dart';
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

  testWidgets('the first screen waits for the splash to reveal it', (
    tester,
  ) async {
    final pending = Completer<SplashArt>();
    final seen = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            seen.add(AppReveal.of(context));
            return const Text('first screen');
          },
        ),
        builder: (context, child) =>
            SplashGate(loadArt: () => pending.future, child: child!),
      ),
    );
    expect(seen.last, isFalse);

    pending.completeError(StateError('no shader'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isA<StateError>());
    expect(seen.last, isTrue);
  });

  testWidgets('the app keeps its state when the splash goes', (tester) async {
    await tester.pumpWidget(_app(() async => throw StateError('no shader')));
    final before = tester.state(find.byType(Scaffold));
    await tester.pumpAndSettle();
    tester.takeException();
    expect(_cover(tester), isNull);
    expect(tester.state(find.byType(Scaffold)), same(before));
  });

  testWidgets('cards stay hidden until the reveal, then come in', (
    tester,
  ) async {
    final revealed = ValueNotifier(false);
    addTearDown(revealed.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: AppReveal(
          revealed: revealed,
          child: const FadeSlideIn(child: Text('card')),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    double opacity() => tester
        .widget<Opacity>(
          find.ancestor(of: find.text('card'), matching: find.byType(Opacity)),
        )
        .opacity;
    expect(opacity(), 0);

    revealed.value = true;
    await tester.pumpAndSettle();
    expect(opacity(), 1);
  });
}
