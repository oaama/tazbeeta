// Frames of the animated no-connection icon, plus checks that it moves and
// that it holds still when the system asks for reduced motion.
// Run with: flutter test --dart-define=DEMO=true test/anim_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sallehli/screens/v4.dart';
import 'demo_test.dart' show boot, settle, shot;
import 'screens_test.dart' show loadFonts;

void main() {
  setUpAll(loadFonts);

  testWidgets('error view keeps moving', (t) async {
    await boot(t, 'en');
    final ctx = t.element(find.byType(Navigator).first);
    Navigator.of(ctx).push(MaterialPageRoute(
        builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('Projects')),
            body: ErrorView(
                message: 'No connection. Check your internet and try again.',
                onRetry: () {}))));
    await settle(t);

    final rings = find.descendant(
        of: find.byType(PulseBadge), matching: find.byType(Transform));
    List<double> scales() =>
        t.widgetList<Transform>(rings).map((w) => w.transform.storage[0]).toList();

    final before = scales();
    expect(before.length, greaterThan(0), reason: 'pulse rings should exist');
    await t.pump(const Duration(milliseconds: 600));
    final after = scales();
    expect(after, isNot(equals(before)), reason: 'the rings should have moved');

    // One 2.4s loop in 16 frames, for a short clip.
    for (var i = 0; i < 16; i++) {
      await shot(t, 'anim_en_${i.toString().padLeft(2, '0')}');
      await t.pump(const Duration(milliseconds: 150));
    }
    expect(t.takeException(), isNull);

    Navigator.of(t.element(find.byType(Navigator).first)).pop();
    await settle(t);
  });

  testWidgets('arabic still frame', (t) async {
    await boot(t, 'ar');
    final ctx = t.element(find.byType(Navigator).first);
    Navigator.of(ctx).push(MaterialPageRoute(
        builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('المشاريع')),
            body: ErrorView(
                message: 'مفيش اتصال. اتأكد من الإنترنت وجرّب تاني.',
                onRetry: () {}))));
    await settle(t);
    await t.pump(const Duration(milliseconds: 900));
    await shot(t, 'anim_ar_error');
    expect(t.takeException(), isNull);
  });

  testWidgets('holds still with reduced motion', (t) async {
    await t.pumpWidget(MaterialApp(
        home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(body: ErrorView(onRetry: () {})))));
    await t.pump();
    final rings = find.descendant(
        of: find.byType(PulseBadge), matching: find.byType(Transform));
    List<double> scales() =>
        t.widgetList<Transform>(rings).map((w) => w.transform.storage[0]).toList();
    final before = scales();
    await t.pump(const Duration(milliseconds: 600));
    expect(scales(), equals(before));
    expect(t.takeException(), isNull);
  });
}
