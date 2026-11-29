// Screens for the company-middleman features: history (favorite, same technician), change time,
// promo code, invite screen, chat note and closed chat. Mobile-size screenshots to shots_demo/.
// Run: flutter test --dart-define=DEMO=true test/v5_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sallehli/api.dart';
import 'package:sallehli/demo.dart';
import 'package:sallehli/screens/home.dart';
import 'package:sallehli/screens/v4.dart';
import 'package:sallehli/screens/v5.dart';
import 'demo_test.dart' show boot, settle, shot;
import 'screens_test.dart' show loadFonts;

void main() {
  setUpAll(loadFonts);
  for (final lang in ['en', 'ar']) {
    testWidgets('v5 $lang', (t) async {
      await boot(t, lang);
      Future<void> open(Widget w, String name, {Future<void> Function()? after}) async {
        final ctx = t.element(find.byType(Navigator).first);
        Navigator.of(ctx).push(MaterialPageRoute(builder: (_) => w));
        await settle(t);
        if (after != null) await after();
        await shot(t, 'v5_${lang}_$name');
        expect(t.takeException(), isNull, reason: 'exception on $name');
        Navigator.of(t.element(find.byType(Navigator).first)).pop();
        await settle(t);
      }

      await DemoBackend.begin('customer',
          first: lang == 'ar' ? 'منى' : 'Mona', last: lang == 'ar' ? 'سمير' : 'Samir');
      final all = DemoBackend.allRequests;
      Map done = all.firstWhere((r) => r['status'] == 'completed', orElse: () => all.first);
      done['status'] = 'completed';
      done['technicianId'] ??= 'tech-1';
      done['technicianName'] = lang == 'ar' ? 'مصطفى' : 'Mostafa';
      done['quote'] ??= {'amount': 600, 'currency': 'EGP', 'scope': 'Replace the kitchen tap', 'version': 1};
      Map quoted = all.firstWhere((r) => r['id'] != done['id'], orElse: () => all.last);
      quoted['status'] = 'quoted';
      quoted['quote'] = {'amount': 800, 'currency': 'EGP', 'scope': 'Two rooms, two coats', 'version': 1};
      quoted['reschedule'] = {'status': 'pending', 'visit': {'date': '2030-01-20', 'time': '11:00'}};

      await open(const HistoryScreen(), 'history');
      await open(QuoteScreen(request: quoted), 'quote');
      await open(QuoteScreen(request: quoted), 'quote_promo', after: () async {
        await t.enterText(find.byType(TextField).first, 'EID20');
        await t.tap(find.byType(FilledButton));
        await settle(t);
      });
      await open(const InviteScreen(), 'invite');
      await open(ChatScreen(request: done), 'chat');
      await open(const ProjectsTab(), 'projects_reschedule');
      await open(
          Scaffold(
              appBar: AppBar(title: const Text('Order')),
              body: Builder(
                  builder: (c) => Center(
                      child: ElevatedButton(
                          onPressed: () => askReschedule(c, quoted),
                          child: const Text('go'))))),
          'reschedule_sheet', after: () async {
        await t.tap(find.text('go'));
        await settle(t);
      });
      await open(const MoreTab(), 'more');
    });
  }
}
