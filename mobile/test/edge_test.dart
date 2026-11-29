// Edge-case sweep: long text, empty data, network errors, large text scale, RTL.
// Run with: flutter test --dart-define=DEMO=true test/edge_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sallehli/api.dart';
import 'package:sallehli/demo.dart';
import 'package:sallehli/screens/home.dart';
import 'package:sallehli/screens/details.dart';
import 'package:sallehli/screens/v4.dart';
import 'package:sallehli/screens/workspace.dart';
import 'demo_test.dart' show boot, settle, shot;
import 'screens_test.dart' show loadFonts;

class _Down extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest r) async =>
      throw const SocketLikeFailure();
  @override
  void close() {}
}

class SocketLikeFailure implements Exception {
  const SocketLikeFailure();
  @override
  String toString() => 'down';
}

const longEn =
    'Air conditioning maintenance with deep cleaning of the indoor and outdoor units plus gas refill and a full electrical safety check';
const longAr =
    'صيانة تكييفات شاملة تنظيف الوحدة الداخلية والخارجية وتعبئة فريون ومراجعة كاملة للسلامة الكهربائية والتأسيس والتمديدات';
const longNameEn = 'Mostafa Abdelrahman Mohamed El-Sayed Al-Taher';
const longNameAr = 'مصطفى عبد الرحمن محمد السيد الطاهر';

void _noop() {}

void main() {
  setUpAll(loadFonts);

  for (final lang in ['en', 'ar']) {
    final ar = lang == 'ar';
    testWidgets('edge $lang', (t) async {
      await boot(t, lang);
      Future<void> open(Widget w, String name) async {
        final ctx = t.element(find.byType(Navigator).first);
        Navigator.of(ctx).push(MaterialPageRoute(builder: (_) => w));
        await settle(t);
        await shot(t, 'edge_${lang}_$name');
        expect(t.takeException(), isNull, reason: 'exception on $name');
        Navigator.of(t.element(find.byType(Navigator).first)).pop();
        await settle(t);
      }

      // ---------- customer, long text ----------
      await DemoBackend.begin('customer',
          first: ar ? 'منى' : 'Mona', last: ar ? 'سمير' : 'Samir');
      for (final r in DemoBackend.allRequests) {
        r['serviceName'] = longEn;
        r['serviceNameAr'] = longAr;
        r['address'] = ar
            ? 'شارع الجمهورية، برج النيل، الدور الحادي عشر، شقة ١٢، المنيا'
            : '11th floor, Nile Tower, 24 Gomhoreya Street, Minya';
        r['description'] = ar ? longAr : longEn;
        if (r['technicianName'] != null)
          r['technicianName'] = ar ? longNameAr : longNameEn;
      }
      for (final s in DemoBackend.allServices) {
        s['name'] = longEn;
        s['nameAr'] = longAr;
      }
      final reqs = await Api.requests();
      final svcs = await Api.services();
      await open(const HomeShell(), 'home_long');
      await open(SearchScreen(services: svcs), 'search_long');
      await open(ServiceDetailsScreen(service: svcs.first as Map),
          'service_long');
      await open(const ProjectsTab(), 'projects_long');
      await open(RequestDetailsScreen(request: reqs.first as Map),
          'details_long');
      await open(const MessagesTab(), 'messages_long');
      await open(ChatScreen(request: reqs.first as Map), 'chat_long');
      await open(const MoreTab(), 'more_long');
      await open(const ProfileScreen(), 'profile_long');

      // ---------- large text scale ----------
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      await settle(t);
      await open(const HomeShell(), 'home_bigtext');
      await open(const ProjectsTab(), 'projects_bigtext');
      await open(const MoreTab(), 'more_bigtext');
      t.platformDispatcher.textScaleFactorTestValue = 1.0;
      await settle(t);

      // ---------- technician, long text + empty ----------
      await DemoBackend.begin('technician',
          first: ar ? 'مصطفى' : 'Mostafa', last: ar ? 'علي' : 'Ali');
      for (final r in DemoBackend.allRequests) {
        r['serviceName'] = longEn;
        r['serviceNameAr'] = longAr;
        r['address'] = ar
            ? 'شارع الجمهورية، برج النيل، الدور الحادي عشر، شقة ١٢، المنيا'
            : '11th floor, Nile Tower, 24 Gomhoreya Street, Minya';
        r['description'] = ar ? longAr : longEn;
        if (r['technicianName'] != null)
          r['technicianName'] = ar ? longNameAr : longNameEn;
      }
      final techReqs = await Api.requests();
      await open(TechnicianHome(onJobs: _noop, onMessages: _noop), 'tech_jobs_long');
      await open(TaskDetailsScreen(request: techReqs.first as Map),
          'tech_task_long');
      await open(const EarningsScreen(), 'tech_earnings_long');
      await open(const MessagesTab(), 'tech_messages_long');
      DemoBackend.allRequests.clear();
      await open(TechnicianHome(onJobs: _noop, onMessages: _noop),
          'tech_jobs_empty');
      await open(const EarningsScreen(), 'tech_earnings_empty');

      // ---------- customer, empty data ----------
      await DemoBackend.begin('customer',
          first: ar ? 'منى' : 'Mona', last: ar ? 'سمير' : 'Samir');
      DemoBackend.allMessages.clear();
      await open(const ProjectsTab(), 'projects_empty');
      await open(const MessagesTab(), 'messages_empty');
      await open(const NotificationsScreen(), 'notifications_empty');
      await open(const HistoryScreen(), 'history_empty');

      // ---------- network down ----------
      final real = Api.client;
      Api.client = _Down();
      await open(const ProjectsTab(), 'projects_error');
      await open(const MessagesTab(), 'messages_error');
      await open(const NotificationsScreen(), 'notifications_error');
      Api.client = real;
    });
  }
}
