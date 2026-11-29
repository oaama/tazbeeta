import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import '../api.dart';
import '../lang.dart';
import '../theme.dart';
import '../widgets.dart';
import 'v4.dart';

// ---------------------------------------------------------------- amounts with a promo code

/// What the customer pays after any promo code. Falls back to the quote amount.
num payableOf(Map r) {
  final p = r['payable'];
  if (p is num) return p;
  return ((r['quote'] as Map?)?['amount'] ?? 0) as num;
}

num discountOf(Map r) => ((r['discount'] as Map?)?['amount'] ?? 0) as num;

String moneyText(Map r, num n) {
  final cur = ((r['quote'] as Map?)?['currency'] ?? 'EGP');
  return '${num2(n)} ${cur == 'EGP' ? L('EGP', 'ج.م') : cur}';
}

// ---------------------------------------------------------------- promo code box

class PromoBox extends StatefulWidget {
  final Map request;
  final ValueChanged<Map> onApplied;
  const PromoBox({super.key, required this.request, required this.onApplied});
  @override
  State<PromoBox> createState() => _PromoBoxState();
}

class _PromoBoxState extends State<PromoBox> {
  final c = TextEditingController();
  bool busy = false;
  String? error;
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  Future<void> apply() async {
    final code = c.text.trim();
    if (code.isEmpty || busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final r = await Api.applyPromo(widget.request['id'], code);
      if (!mounted) return;
      toast(context, 'Code applied', 'تم تطبيق الكود');
      widget.onApplied(r);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = trErr(e.toString());
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.request['discount'] as Map?;
    if (d != null) {
      return Container(
          margin: const EdgeInsets.only(top: 14),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: const Color(0xFFE9F7EF), borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            const Icon(Icons.local_offer_outlined, color: kOk, size: 20),
            const SizedBox(width: 10),
            Expanded(
                child: Text(
                    '${L('Code', 'الكود')} ${d['code']}: -${moneyText(widget.request, d['amount'] as num)}',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: kOk)))
          ]));
    }
    return Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            border: Border.all(color: kBorder), borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.local_offer_outlined, color: kTeal, size: 18),
            const SizedBox(width: 8),
            T('Have a promo code?', 'عندك كود خصم؟',
                style: const TextStyle(fontWeight: FontWeight.w700))
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
                child: TextField(
                    controller: c,
                    textCapitalization: TextCapitalization.characters,
                    onSubmitted: (_) => apply(),
                    decoration: InputDecoration(
                        isDense: true,
                        hintText: L('Enter code', 'اكتب الكود'),
                        border: const OutlineInputBorder()))),
            const SizedBox(width: 8),
            FilledButton(
                onPressed: busy ? null : apply,
                style: FilledButton.styleFrom(
                    backgroundColor: kTeal, minimumSize: const Size(80, 44)),
                child: busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : T('Apply', 'تطبيق'))
          ]),
          if (error != null)
            Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(error!, style: const TextStyle(color: kError, fontSize: 12.5)))
        ]));
  }
}

// ---------------------------------------------------------------- ask to change the visit time

/// Asks the company to move the visit. Returns true when a request was sent.
Future<bool> askReschedule(BuildContext context, Map r) async {
  Map? visit;
  final why = TextEditingController();
  String? error;
  bool busy = false;
  final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
          builder: (ctx, set) => Padding(
              padding: EdgeInsets.fromLTRB(
                  20, 20, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
              child: SingleChildScrollView(
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    T('Ask for a new time', 'اطلب ميعاد جديد',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    T('The Tazbeeta team checks it with your technician and confirms. Your current time stays until then.',
                        'فريق تظبيطة بيراجعه مع الفني وبيأكد لك. ميعادك الحالي بيفضل زي ما هو لحد وقتها.',
                        style: const TextStyle(color: kMuted, fontSize: 12.5, height: 1.5)),
                    const SizedBox(height: 14),
                    VisitPicker(value: visit, onChanged: (v) => set(() => visit = v)),
                    const SizedBox(height: 12),
                    TextField(
                        controller: why,
                        maxLength: 200,
                        decoration: InputDecoration(
                            hintText: L('Reason (optional)', 'السبب (اختياري)'),
                            border: const OutlineInputBorder())),
                    if (error != null)
                      Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(error!, style: const TextStyle(color: kError))),
                    PrimaryButton(L('Send request', 'ابعت الطلب'),
                        busy: busy,
                        onTap: visit == null
                            ? null
                            : () async {
                                set(() {
                                  busy = true;
                                  error = null;
                                });
                                try {
                                  await Api.reschedule(r['id'], visit!, why.text.trim());
                                  if (ctx.mounted) Navigator.pop(ctx, true);
                                } catch (e) {
                                  set(() {
                                    busy = false;
                                    error = trErr(e.toString());
                                  });
                                }
                              })
                  ])))));
  why.dispose();
  if (sent == true && context.mounted) {
    toast(context, 'Request sent. The team will confirm.', 'تم إرسال الطلب. الفريق هيأكد لك.');
  }
  return sent == true;
}

/// Small status line for a pending or answered time-change request.
Widget rescheduleNote(Map r) {
  final x = r['reschedule'] as Map?;
  if (x == null) return const SizedBox.shrink();
  final st = x['status'];
  final v = x['visit'] as Map?;
  if (st == 'pending') {
    return _note(Icons.schedule, kAmber,
        L('New time requested: ${visitText(v ?? {})}. Waiting for the team.',
            'طلبت ميعاد جديد: ${visitText(v ?? {})}. مستني رد الفريق.'));
  }
  if (st == 'declined') {
    return _note(Icons.info_outline, kMuted,
        L('The team could not move the visit. Your first time stays.',
            'الفريق مقدرش يغيّر الميعاد. ميعادك الأول زي ما هو.'));
  }
  return const SizedBox.shrink();
}

Widget _note(IconData i, Color c, String t) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(i, size: 16, color: c),
      const SizedBox(width: 6),
      Expanded(child: Text(t, style: TextStyle(fontSize: 12.5, color: c)))
    ]));

// ---------------------------------------------------------------- book again with the same technician

/// Creates a new request like an old one. The customer only states a preference. The company still assigns.
Future<void> rebookSame(BuildContext context, Map r) async {
  try {
    await Api.rebook(r['id'], same: true);
    if (context.mounted) {
      toast(context, 'Sent to the team. They will send you a quote.',
          'اتبعت للفريق. هيبعتولك عرض سعر.');
    }
  } catch (e) {
    if (context.mounted) toast(context, trErr(e.toString()), trErr(e.toString()), ok: false);
  }
}

class FavButton extends StatelessWidget {
  final bool on;
  final VoidCallback onTap;
  const FavButton({super.key, required this.on, required this.onTap});
  @override
  Widget build(BuildContext context) => IconButton(
      tooltip: L('Favorite technician', 'فني مفضّل'),
      onPressed: onTap,
      icon: Icon(on ? Icons.favorite : Icons.favorite_border,
          color: on ? kError : kMuted, size: 22));
}

// ---------------------------------------------------------------- invite friends and my codes

class InviteScreen extends StatefulWidget {
  const InviteScreen({super.key});
  @override
  State<InviteScreen> createState() => _InviteState();
}

class _InviteState extends State<InviteScreen> {
  Map? data;
  String? error;
  Future<void> load() async {
    setState(() {
      data = null;
      error = null;
    });
    try {
      final d = await Api.myPromos();
      if (mounted) setState(() => data = d);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  Widget build(BuildContext context) {
    final promos = ((data?['promos'] as List?) ?? []).cast<Map>();
    final code = '${data?['referralCode'] ?? ''}';
    return Scaffold(
        appBar: AppBar(title: T('Invite friends', 'ادعو صحابك')),
        body: error != null
            ? ErrorView(message: error, onRetry: load)
            : data == null
                ? const LoadingView()
                : ListView(padding: const EdgeInsets.all(20), children: [
                    Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                            color: const Color(0xFFE6F4F3), borderRadius: BorderRadius.circular(16)),
                        child: Column(children: [
                          T('Your invite code', 'كود الدعوة بتاعك',
                              style: const TextStyle(color: kMuted, fontSize: 12.5)),
                          const SizedBox(height: 8),
                          Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(code,
                                  style: const TextStyle(
                                      fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: 1.5, color: kTeal))),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                              onPressed: () async {
                                await Clipboard.setData(ClipboardData(text: code));
                                if (context.mounted) toast(context, 'Code copied', 'تم نسخ الكود');
                              },
                              icon: const Icon(Icons.copy, size: 18),
                              label: T('Copy code', 'انسخ الكود'))
                        ])),
                    const SizedBox(height: 14),
                    T('Your friend types this code when creating an account. When your friend finishes a first job, you both get a 10% discount code (up to 100 EGP).',
                        'صاحبك يكتب الكود ده وهو بيعمل حساب. لما يخلّص أول شغل، انتم الاتنين بتاخدوا كود خصم 10% (لحد 100 جنيه).',
                        style: const TextStyle(color: kMuted, height: 1.6)),
                    if ((data?['invited'] ?? 0) > 0)
                      Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text('${L('Friends joined', 'صحاب انضموا')}: ${data!['invited']}',
                              style: const TextStyle(fontWeight: FontWeight.w700))),
                    sectionTitle('Your discount codes', 'أكواد الخصم بتاعتك'),
                    if (promos.isEmpty)
                      T('No codes yet. Codes you earn show up here. Enter one on the quote screen.',
                          'مفيش أكواد لسه. الأكواد اللي بتكسبها بتظهر هنا. اكتبها في شاشة عرض السعر.',
                          style: const TextStyle(color: kMuted))
                    else
                      for (final p in promos)
                        Card(
                            child: ListTile(
                                leading: const Icon(Icons.local_offer_outlined, color: kTeal),
                                title: Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Text('${p['code']}',
                                        style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1))),
                                subtitle: Text(p['type'] == 'percent'
                                    ? '${p['value']}% ${L('off', 'خصم')}'
                                    : '${p['value']} ${L('EGP off', 'جنيه خصم')}'),
                                trailing: IconButton(
                                    icon: const Icon(Icons.copy, size: 18),
                                    onPressed: () async {
                                      await Clipboard.setData(ClipboardData(text: '${p['code']}'));
                                      if (context.mounted) toast(context, 'Code copied', 'تم نسخ الكود');
                                    })))
                  ]));
  }
}
