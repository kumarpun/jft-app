import 'package:flutter/material.dart';
import '../screens/sets_page.dart';
import '../theme/app_theme.dart';
import 'ticket.dart';
import 'ui.dart';

enum SetKind { form, exam, pdf }

class SetRowData {
  final SetKind kind; // PDFs are listed on their own page
  final String title, meta;
  final String? group; // folder name; rows sharing it are listed together under a header
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool strongMeta; // [meta] in bold blue instead of grey
  const SetRowData({required this.title, this.meta = '', this.group, this.trailing, this.onTap, this.strongMeta = false, this.kind = SetKind.form});
}

List<SetRowData> rowsOf(SetKind kind, List<SetRowData> rows) => [for (final r in rows) if (r.kind == kind) r];

/// The sets of [rows] by folder name in first-appearance order; sets without a folder come first under null.
/// PDFs are left out, they have their own page behind [RowsTile].
Map<String?, List<SetRowData>> groupRows(List<SetRowData> rows) {
  final groups = <String?, List<SetRowData>>{};
  for (final r in rows) {
    if (r.kind != SetKind.pdf) groups.putIfAbsent((r.group ?? '').isEmpty ? null : r.group, () => []).add(r);
  }
  return {null: ?groups[null], ...groups};
}

/// Category or package card, same look as the opening-date ticket on the Free sets tab:
/// pills, heading, [note] and a "View sets" button that opens the sets on their own page.
class SetCard extends StatelessWidget {
  final String heading, note;
  final List<SetRowData> rows;
  final Widget? extra; // under the button
  final Widget? footer; // on the ticket stub; no stub without it
  final Widget? topRight; // beside the pills, instead of the medallion
  final int? count; // overrides the set count in the pill (e.g. locked rows not listed)
  final Color? tint; // outline colour (e.g. green for purchased)
  final int? days; // shown as a second pill
  final bool plain; // simple card of the Free sets tab: only the count, heading and button
  const SetCard({super.key, required this.heading, required this.rows, this.note = '', this.extra, this.footer, this.topRight, this.count, this.days, this.tint, this.plain = false});

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final titleColor = Theme.of(context).brightness == Brightness.dark ? AppColors.accent : ticketBlue;
    final docs = rowsOf(SetKind.pdf, rows).length;
    final n = count ?? rows.length - docs;
    final onlyPdfs = n == 0 && docs > 0;
    final countText = onlyPdfs ? '$docs ${docs == 1 ? 'PDF' : 'PDFs'}' : '$n ${n == 1 ? 'set' : 'sets'}';
    final d = days ?? 0;
    void openSets() => Navigator.push(context, MaterialPageRoute(builder: (_) => SetsPage(title: heading, rows: rows)));

    final slim = plain || topRight != null; // Free sets and My Packages; Buy Packages keeps the taller button
    final button = Ink(
      decoration: BoxDecoration(gradient: ticketSkyGradient, borderRadius: BorderRadius.circular(22)),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: openSets,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, slim ? 3 : 7, 8, slim ? 3 : 7),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(onlyPdfs ? 'View PDFs' : 'View sets', style: const TextStyle(color: AppColors.primary, fontSize: 15.5, fontWeight: FontWeight.w800)),
            const SizedBox(width: 2),
            const Icon(Icons.chevron_right_rounded, size: 24, color: AppColors.primary),
          ]),
        ),
      ),
    );
    if (plain) return FadeSlide(child: _plain(context, countText, button));

    final pills = Wrap(spacing: 6, runSpacing: 6, children: [
      TicketTag(icon: Icons.layers_rounded, text: countText, size: 13),
      if (d > 0) TicketTag(icon: Icons.timer_outlined, text: '$d ${d == 1 ? 'day' : 'days'}', size: 13, red: true),
    ]);
    final main = [
      const SizedBox(height: 9),
      Text(
        heading,
        style: TextStyle(
          color: titleColor,
          fontSize: 28,
          fontWeight: FontWeight.w900,
          height: 1.15,
          letterSpacing: .4,
          // w900 is the heaviest weight; a hard same-colour edge thickens the strokes further
          shadows: [Shadow(color: titleColor, offset: const Offset(.5, 0)), Shadow(color: titleColor, offset: const Offset(-.5, 0))],
        ),
      ),
      if (note.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text(note, style: TextStyle(color: pal.muted, fontSize: 13, fontWeight: FontWeight.w600)),
      ],
      if (rows.isNotEmpty) ...[
        const SizedBox(height: 10),
        button,
      ],
    ];

    return FadeSlide(
      child: TicketCard(
        strong: true,
        outline: tint,
        stubHeight: 64,
        body: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (topRight != null)
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [Expanded(child: pills), const SizedBox(width: 8), topRight!]),
                ...main,
              ])
            else
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [pills, ...main])),
                const SizedBox(width: 12),
                GestureDetector(onTap: rows.isEmpty ? null : openSets, child: const TicketMedallion(icon: Icons.menu_book_rounded)),
              ]),
            if (extra != null) ...[const SizedBox(height: 14), extra!],
          ]),
        ),
        stub: footer,
      ),
    );
  }

  Widget _plain(BuildContext context, String count, Widget button) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [context.pal.surface, context.pal.primarySoft]),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Theme.of(context).colorScheme.primary, width: 1.4),
          boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: .10), blurRadius: 18, offset: const Offset(0, 6))],
        ),
        child: Material(
          type: MaterialType.transparency, // above the background, so the button's ink stays visible
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(gradient: AppColors.brandGradient, borderRadius: BorderRadius.circular(20), boxShadow: AppColors.glow),
              child: Text(count, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11)),
            ),
            const SizedBox(height: 8),
            Container(width: 24, height: 3, decoration: BoxDecoration(gradient: AppColors.accentGradient, borderRadius: BorderRadius.circular(3))),
            const SizedBox(height: 6),
            Text(heading, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -.3, color: context.pal.text)),
            const SizedBox(height: 10),
            button,
          ]),
        ),
      );
}

/// Distinct non-empty category names of [tests], in order.
List<String> cats(Iterable<dynamic> tests) =>
    {for (final t in tests) if ((t.category ?? '').toString().isNotEmpty) t.category.toString()}.toList();

/// Card heading: category name(s) of [tests], else [fallback].
String heading(Iterable<dynamic> tests, String fallback) {
  final c = cats(tests);
  return c.isEmpty ? fallback : c.join(' · ');
}
