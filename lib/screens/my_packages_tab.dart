import 'package:flutter/material.dart';
import '../models.dart';
import '../state/auth_controller.dart';
import '../theme/app_theme.dart';
import '../util.dart';
import '../widgets/load_view.dart';
import '../widgets/set_card.dart';
import '../widgets/ui.dart';
import 'form_screen.dart';
import 'pdf_screen.dart';
import 'take_test_screen.dart';

class MyPackagesTab extends StatelessWidget {
  final AuthController auth;
  final VoidCallback onChanged;
  const MyPackagesTab({super.key, required this.auth, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return LoadView<List<Purchase>>(
      // Only active packages; expired ones are hidden and can be re-bought under Buy Packages.
      // Packages whose folders are all unpublished come back with no sets: hide them too, unless they have PDFs.
      load: () async => (await auth.repo.myPackages()).where((p) => p.status == 'active' && (p.tests.isNotEmpty || p.pdfs.isNotEmpty)).toList(),
      isEmpty: (l) => l.isEmpty,
      emptyTitle: 'No active packages',
      emptyText: 'Packages you buy show up here. Browse Buy Packages to get started.',
      emptyIcon: Icons.local_library_outlined,
      builder: (c, list) => ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: list.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (c, i) => _card(c, list[i]),
      ),
    );
  }

  Widget _card(BuildContext context, Purchase p) {
    final active = p.status == 'active';
    // Taken now, not on tap: finishing a test rebuilds this tab, and the open sets page would keep a dead context.
    final nav = Navigator.of(context);
    return SetCard(
      heading: p.title ?? heading(p.tests, p.name),
      count: p.tests.length,
      days: p.days,
      note: [
        // Only for several categories: the package's name doesn't follow when its category is renamed.
        if (p.title == null && cats(p.tests).length > 1) p.name,
        if (p.status == 'pending') 'Complete payment via WhatsApp; access unlocks once approved.',
      ].join('\n'),
      topRight: active ? _timeLeft(p) : null,
      footer: active ? null : _inactive(context, p),
      rows: [
        if (active) ...[
          for (final d in p.pdfs) pdfRow(nav, auth, d),
          for (final t in p.tests)
            SetRowData(
              kind: t.isForm ? SetKind.form : SetKind.exam,
              title: t.title,
              group: t.folder,
              meta: [if (!t.isForm) '${t.questionCount} ${t.questionCount == 1 ? 'question' : 'questions'}', if (t.durationSeconds > 0) formatDuration(t.durationSeconds)].join(' · '),
              trailing: Icon(t.isForm ? Icons.open_in_new_rounded : Icons.chevron_right_rounded, size: t.isForm ? 24 : 30, color: AppColors.goldDeep),
              onTap: () => _open(nav, t),
            ),
        ],
      ],
    );
  }

  /// Time left of an active package, counting down.
  Widget _timeLeft(Purchase p) => Container(
        padding: const EdgeInsets.fromLTRB(9, 5, 12, 5),
        decoration: BoxDecoration(gradient: AppColors.brandGradient, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.hourglass_bottom_rounded, size: 15, color: AppColors.gold),
          const SizedBox(width: 5),
          LiveLeft(
            seconds: p.secondsLeft ?? 0,
            builder: (l) => Text(
              l,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                fontFeatures: [FontFeature.tabularFigures()], // digits keep their place while ticking
              ),
            ),
          ),
        ]),
      );

  /// Ticket stub of a pending or expired package.
  Widget _inactive(BuildContext context, Purchase p) {
    final pending = p.status == 'pending';
    ButtonStyle style([Color? color]) => OutlinedButton.styleFrom(
          minimumSize: const Size(0, 34),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          foregroundColor: color,
          side: color == null ? null : BorderSide(color: color),
          textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
        );
    return Row(children: [
      Expanded(
        child: Text(pending ? 'Pending approval' : 'Expired',
            style: TextStyle(color: pending ? AppColors.warn : AppColors.danger, fontSize: 14.5, fontWeight: FontWeight.w800)),
      ),
      if (pending) ...[
        OutlinedButton(style: style(), onPressed: () => _resend(context, p), child: const Text('Resend')),
        const SizedBox(width: 6),
        OutlinedButton(style: style(AppColors.danger), onPressed: () => _cancel(context, p), child: const Text('Cancel')),
      ],
    ]);
  }

  Future<void> _resend(BuildContext c, Purchase p) async {
    try {
      await auth.repo.resendRequest(p.id);
      if (c.mounted) toast(c, 'Request re-sent. The admin has been notified.');
    } catch (e) {
      if (c.mounted) toast(c, '$e', error: true);
    }
  }

  Future<void> _cancel(BuildContext c, Purchase p) async {
    final ok = await showDialog<bool>(
      context: c,
      builder: (d) => AlertDialog(
        title: const Text('Cancel request?'),
        content: Text('Your request for ${p.name} will be withdrawn and removed from the admin. You can request it again later.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Keep')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Cancel request')),
        ],
      ),
    );
    if (ok != true || !c.mounted) return;
    try {
      await auth.repo.cancelRequest(p.id);
      if (!c.mounted) return;
      toast(c, 'Request cancelled.');
      onChanged();
    } catch (e) {
      if (c.mounted) toast(c, '$e', error: true);
    }
  }

  Future<void> _open(NavigatorState nav, PackageTest t) async {
    if (t.isForm) {
      await nav.push(MaterialPageRoute(builder: (_) => FormScreen(title: t.title, url: t.formUrl!, durationSeconds: t.durationSeconds)));
      return;
    }
    await nav.push(MaterialPageRoute(builder: (_) => TakeTestScreen(auth: auth, testId: t.id)));
    onChanged();
  }
}
