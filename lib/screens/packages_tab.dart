import 'package:flutter/material.dart';
import '../api/api_client.dart';
import '../models.dart';
import '../state/auth_controller.dart';
import '../theme/app_theme.dart';
import '../util.dart';
import '../widgets/ticket.dart';
import '../widgets/load_view.dart';
import '../widgets/set_card.dart';
import '../widgets/ui.dart';
import 'take_test_screen.dart';

/// Packages on sale. "View sets" also lists the free exams (questions added by the admin) of the package's category.
class PackagesTab extends StatelessWidget {
  final AuthController auth;
  final VoidCallback onChanged;
  const PackagesTab({super.key, required this.auth, required this.onChanged});

  /// What can still be bought, and the free exams to list inside the matching packages.
  Future<(List<Package>, List<TestSummary>)> _load() async {
    var all = const <Package>[];
    var free = const <TestSummary>[];
    // Future.wait rethrows the original error, so its message can be shown as is.
    await Future.wait([
      auth.repo.packages().then((l) => all = l),
      auth.repo.freeTests().then((l) => free = l),
    ]);
    return (
      // Purchased (active) packages live under My Packages; only show what can still be bought here.
      [for (final p in all) if (p.myStatus != 'active') p],
      [for (final t in free) if (t.questionCount > 0) t],
    );
  }

  static List<String> _names(Package p) => {...p.setCategories, for (final k in p.categories) k.$1}.toList();

  /// Linked packages (same [Package.linkId], more than one on sale) keyed by link, sorted by length, price, id.
  static Map<String, List<Package>> _linked(List<Package> all) {
    final m = <String, List<Package>>{};
    for (final p in all) {
      if (p.linkId != null) (m[p.linkId!] ??= []).add(p);
    }
    m.removeWhere((_, l) => l.length < 2);
    for (final l in m.values) {
      int len(Package p) => p.days > 0 ? p.days : 1 << 30;
      l.sort((a, b) {
        final d = len(a).compareTo(len(b));
        if (d != 0) return d;
        final pr = a.price.compareTo(b.price);
        return pr != 0 ? pr : a.id.compareTo(b.id);
      });
    }
    return m;
  }

  /// Title of a linked group: the original category's name (lowest link rank).
  static String _leadName(List<Package> l) {
    final lead = l.reduce((a, b) => b.linkRank < a.linkRank ? b : a);
    return lead.linkName ?? _names(lead).firstOrNull ?? lead.name;
  }

  /// [title] is the card's heading.
  Future<void> _buy(BuildContext c, Package p, String title) async {
    final cats = _names(p);
    final ok = await showDialog<bool>(
      context: c,
      builder: (d) {
        final pal = d.pal;
        Widget row(String label, String value, {bool strong = false}) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 78, child: Text(label, style: TextStyle(color: pal.muted, fontSize: 13.5, fontWeight: FontWeight.w600))),
                Expanded(
                  child: Text(value,
                      style: TextStyle(color: strong ? Theme.of(d).colorScheme.primary : pal.text, fontSize: strong ? 17 : 14.5, fontWeight: strong ? FontWeight.w900 : FontWeight.w700)),
                ),
              ]),
            );
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Center(
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(gradient: AppColors.heroGradient, shape: BoxShape.circle, boxShadow: AppColors.glow),
                  child: const Icon(Icons.shopping_bag_outlined, color: Colors.white, size: 26),
                ),
              ),
              const SizedBox(height: 14),
              Text('Confirm purchase', textAlign: TextAlign.center, style: TextStyle(color: pal.text, fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: pal.surface2, borderRadius: BorderRadius.circular(16)),
                child: Column(children: [
                  if (cats.isNotEmpty) row('Category', title),
                  row('Package', '${cats.length == 1 ? '' : '${p.name} · '}${p.days} ${p.days == 1 ? 'day' : 'days'}'),
                  row('Price', 'रु ${_num(p.price)}', strong: true),
                ]),
              ),
              const SizedBox(height: 14),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.chat_outlined, size: 17, color: pal.muted),
                const SizedBox(width: 8),
                Expanded(child: Text('You will finish the payment on WhatsApp.', style: TextStyle(color: pal.muted, fontSize: 13, height: 1.35))),
              ]),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                  child: OutlinedButton(onPressed: () => Navigator.pop(d, false), child: const Text('No')),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Yes, buy')),
                ),
              ]),
            ]),
          ),
        );
      },
    );
    if (ok != true || !c.mounted) return;
    try {
      final r = await auth.repo.requestPackage(p.id, category: p.category);
      if (!c.mounted) return;
      if (r.whatsappUrl != null) await openUrl(c, r.whatsappUrl!);
      if (c.mounted) toast(c, r.status == 'active' ? 'Package activated' : 'Request sent. Finish payment on WhatsApp.');
      onChanged();
    } catch (e) {
      if (c.mounted) toast(c, '$e', error: true);
    }
  }

  Future<void> _cancel(BuildContext c, Package p) async {
    final ok = await showDialog<bool>(
      context: c,
      builder: (d) => AlertDialog(
        title: const Text('Cancel request?'),
        content: Text('Your request for ${p.name} will be withdrawn.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Keep')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Cancel request')),
        ],
      ),
    );
    if (ok != true || !c.mounted) return;
    try {
      var ids = p.pendingIds;
      if (ids.isEmpty) {
        // older server: find the pending purchase(s) for this package ourselves
        final mine = await auth.repo.myPackages();
        final tids = {for (final t in p.tests) t.id};
        ids = [for (final m in mine) if (m.status == 'pending' && (m.packageId == p.id || m.tests.any((t) => tids.contains(t.id)))) m.id];
      }
      if (ids.isEmpty) throw ApiException('No pending request found.');
      for (final id in ids) {
        await auth.repo.cancelRequest(id);
      }
      if (c.mounted) toast(c, 'Request cancelled');
      onChanged();
    } catch (e) {
      if (c.mounted) toast(c, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LoadView<(List<Package>, List<TestSummary>)>(
      load: _load,
      isEmpty: (d) => d.$1.isEmpty,
      emptyTitle: 'Nothing to buy right now',
      emptyText: 'Your purchased packages are under My Packages.',
      emptyIcon: Icons.storefront_outlined,
      builder: (c, data) {
        final (all, free) = data;
        final linked = _linked(all);
        final leadOf = {for (final e in linked.entries) e.key: _leadName(e.value)};
        return _Filtered(
          all: all,
          labelOf: (p) {
            final lead = leadOf[p.linkId];
            if (lead != null) return lead;
            final n = _names(p);
            return n.isEmpty ? p.name : n.join(', ');
          },
          builder: (c, list) {
            // Linked cards merge into one card at the first one's place, with a chip per length/price.
            final items = <List<Package>>[];
            final placed = <String>{};
            for (final p in list) {
              final l = linked[p.linkId];
              if (l == null) {
                items.add([p]);
              } else if (placed.add(p.linkId!)) {
                items.add([for (final x in l) if (list.contains(x)) x]);
              }
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (c, i) {
                final l = items[i];
                if (l.length == 1) return _card(c, l.first, free);
                return _LinkedCard(
                  key: ValueKey('link:${l.first.linkId}'),
                  variants: l,
                  // One key for every variant so the card isn't rebuilt from scratch while switching length.
                  build: (c, p, chips) => _card(c, p, free, heading: leadOf[p.linkId], chips: chips, key: ValueKey('link:${p.linkId}')),
                );
              },
            );
          },
        );
      },
    );
  }

  static String _meta(int questions, int seconds) =>
      [if (questions > 0) '$questions ${questions == 1 ? 'question' : 'questions'}', if (seconds > 0) formatDuration(seconds)].join(' · ');

  Future<void> _take(NavigatorState nav, TestSummary t) async {
    await nav.push(MaterialPageRoute(builder: (_) => TakeTestScreen(auth: auth, testId: t.id)));
    onChanged();
  }

  /// Buy Now, Cancel request or the Purchased mark, depending on the package's status.
  Widget _action(BuildContext context, Package p, String title) {
    const size = Size(0, 40);
    const text = TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800);
    if (p.myStatus == 'active') {
      return const Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        Icon(Icons.check_circle_rounded, size: 20, color: AppColors.ok),
        SizedBox(width: 6),
        Text('Purchased', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ok)),
      ]);
    }
    if (p.myStatus == 'pending') {
      return OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.danger,
          side: BorderSide(color: AppColors.danger.withValues(alpha: .5)),
          minimumSize: size,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          textStyle: text.copyWith(fontSize: 13.5),
        ),
        onPressed: () => _cancel(context, p),
        child: const FittedBox(fit: BoxFit.scaleDown, child: Text('Cancel request', maxLines: 1)),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: ticketGoldGradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [BoxShadow(color: ticketGold.withValues(alpha: .35), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent, // the gradient behind shows through
          foregroundColor: AppColors.primaryDark,
          elevation: 0,
          minimumSize: size,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          textStyle: text,
        ),
        onPressed: () => _buy(context, p, title),
        child: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.shopping_cart_outlined, size: 18), SizedBox(width: 8), Text('Buy Now')]),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, Package p, List<TestSummary> free, {String? heading, Widget? chips, Key? key}) {
    final status = p.myStatus;
    // Taken now, not on tap: finishing a test rebuilds this tab, and the open sets page would keep a dead context.
    final nav = Navigator.of(context);
    final names = _names(p);
    final title = heading ?? (names.isEmpty ? p.name : names.join(', '));
    return SetCard(
      key: key ?? ValueKey(p.id),
      heading: title,
      days: p.days,
      tint: status == 'active' ? AppColors.ok : null,
      // Only for several categories: the package's name doesn't follow when its category is renamed.
      note: names.length > 1 ? p.name : '',
      extra: chips,
      // Ticket stub: price left, action right.
      footer: Row(children: [
        Expanded(
          flex: 4,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                Text('रु ${_num(p.price)}', style: TextStyle(fontSize: 22, height: 1.15, fontWeight: FontWeight.w900, color: Theme.of(context).colorScheme.primary)),
                if (p.originalPrice != null && p.originalPrice! > p.price) ...[
                  const SizedBox(width: 9),
                  CustomPaint(
                    foregroundPainter: const _StrikePainter(),
                    child: Text('रु ${_num(p.originalPrice!)}', style: TextStyle(color: context.pal.muted, fontSize: 13, fontWeight: FontWeight.w800)),
                  ),
                ],
              ]),
              if (status == 'pending')
                Row(children: [
                  const Icon(Icons.schedule_rounded, size: 14, color: AppColors.goldDeep),
                  const SizedBox(width: 4),
                  Text('Requested', style: TextStyle(color: context.pal.muted, fontSize: 12.5, fontWeight: FontWeight.w700)),
                ]),
            ]),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(flex: 5, child: _action(context, p, title)),
      ]),
      rows: [
        for (final d in p.pdfs)
          SetRowData(
            kind: SetKind.pdf,
            title: d.title,
            meta: 'PDF · ${d.sizeLabel}',
            trailing: Icon(Icons.lock_outline_rounded, size: 20, color: context.pal.muted),
          ),
        for (final t in p.tests)
          SetRowData(
            kind: t.isForm ? SetKind.form : SetKind.exam,
            title: t.title,
            group: t.folder,
            meta: _meta(t.questionCount, t.durationSeconds),
            trailing: Icon(Icons.lock_outline_rounded, size: 20, color: context.pal.muted),
          ),
        for (final t in free)
          if (p.inCategory(t.category))
            SetRowData(
              kind: SetKind.exam,
              title: t.title,
              group: t.folder,
              strongMeta: true,
              meta: _meta(t.questionCount, t.durationSeconds),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(gradient: AppColors.goldGradient, borderRadius: BorderRadius.circular(20)),
                  child: const Text('FREE', style: TextStyle(color: AppColors.primary, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.chevron_right_rounded, size: 30, color: AppColors.goldDeep),
              ]),
              onTap: () => _take(nav, t),
            ),
      ],
    );
  }
}

/// One card for linked packages (e.g. 1/2/3 week copies of a category): a chip per length/price picks the package shown.
class _LinkedCard extends StatefulWidget {
  final List<Package> variants;
  final Widget Function(BuildContext, Package, Widget chips) build;
  const _LinkedCard({super.key, required this.variants, required this.build});
  @override
  State<_LinkedCard> createState() => _LinkedCardState();
}

class _LinkedCardState extends State<_LinkedCard> {
  static const _labelSize = 14.5, _tilePad = 6.0, _tileBorder = 1.4;
  int _sel = 0;

  static String _length(int d) => d <= 0
      ? ''
      : d % 30 == 0
          ? '${d ~/ 30} ${d == 30 ? 'month' : 'months'}'
          : d % 7 == 0
              ? '${d ~/ 7} ${d == 7 ? 'week' : 'weeks'}'
              : '$d ${d == 1 ? 'day' : 'days'}';

  @override
  Widget build(BuildContext context) {
    final v = widget.variants;
    final sel = _sel.clamp(0, v.length - 1);
    final pal = context.pal;
    String label(Package p) => _length(p.days).isEmpty ? p.name : _length(p.days);

    Widget option(int i, double width, double scale) {
      final on = i == sel;
      return Semantics(
        button: true,
        selected: on,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _sel = i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: width,
            padding: const EdgeInsets.symmetric(horizontal: _tilePad, vertical: 7),
            decoration: BoxDecoration(
              color: on ? AppColors.primary : pal.surface,
              borderRadius: BorderRadius.circular(14),
              // Same width in both states so tiles don't shift on tap.
              border: Border.all(color: on ? ticketGold : pal.border, width: _tileBorder),
            ),
            child: Column(children: [
              Text(label(v[i]), maxLines: 1, softWrap: false, style: TextStyle(fontSize: _labelSize * scale, fontWeight: FontWeight.w800, color: on ? Colors.white : pal.text)),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('रु ${_num(v[i].price)}', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: on ? ticketGold : pal.text)),
              ),
            ]),
          ),
        ),
      );
    }

    // Plan tiles, at most three per line so they stay readable. When the longest label doesn't fit,
    // every label shrinks by the same factor so all options keep one font size.
    final chips = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('CHOOSE YOUR PLAN', style: TextStyle(color: pal.text, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
        const SizedBox(height: 7),
        LayoutBuilder(builder: (c, box) {
          const gap = 8.0;
          final perRow = v.length == 4 ? 2 : (v.length < 3 ? v.length : 3);
          final width = ((box.maxWidth - gap * (perRow - 1)) / perRow).floorToDouble();
          final slot = width - 2 * (_tilePad + _tileBorder) - 2; // minus rounding margin
          final widest = [
            for (final p in v)
              (TextPainter(
                text: TextSpan(text: label(p), style: DefaultTextStyle.of(c).style.merge(const TextStyle(fontSize: _labelSize, fontWeight: FontWeight.w900))),
                textDirection: TextDirection.ltr,
                textScaler: MediaQuery.textScalerOf(c),
              )..layout())
                  .width,
          ].reduce((a, b) => a > b ? a : b);
          final scale = widest <= slot ? 1.0 : slot / widest;
          return SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: gap,
              runSpacing: gap,
              children: [for (var i = 0; i < v.length; i++) option(i, width, scale)],
            ),
          );
        }),
    ]);
    return widget.build(context, v[sel], chips);
  }
}

/// "Search category" field above a list of packages; [builder] gets the filtered list.
class _Filtered extends StatefulWidget {
  final List<Package> all;
  final String Function(Package) labelOf;
  final Widget Function(BuildContext, List<Package>) builder;
  const _Filtered({required this.all, required this.labelOf, required this.builder});
  @override
  State<_Filtered> createState() => _FilteredState();
}

class _FilteredState extends State<_Filtered> {
  @override
  Widget build(BuildContext context) => SearchHost(
      options: {for (final p in widget.all) widget.labelOf(p)}.toList(),
      builder: (c, q, sel, box) {
        bool match(String label, String name) => (sel == null || label == sel) && (q.isEmpty || label.toLowerCase().contains(q) || name.toLowerCase().contains(q));
        final shown = [for (final p in widget.all) if (match(widget.labelOf(p), p.name)) p];
        return Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), child: box),
          Expanded(child: shown.isEmpty ? Center(child: Text('No matching category.', style: TextStyle(color: context.pal.muted))) : widget.builder(c, shown)),
        ]);
      });
}

String _num(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);

/// Slanted red line through the old price.
class _StrikePainter extends CustomPainter {
  const _StrikePainter();
  @override
  void paint(Canvas canvas, Size s) => canvas.drawLine(
      Offset(-3, s.height * .66),
      Offset(s.width + 3, s.height * .34),
      Paint()
        ..color = const Color(0xFFE53935)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round);

  @override
  bool shouldRepaint(_StrikePainter old) => false;
}
