import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/exam_icon.dart';
import '../widgets/set_card.dart';
import '../widgets/ui.dart';
import 'tests_tab.dart' show TestCard;

/// All sets of one package on their own page.
class SetsPage extends StatelessWidget {
  final String title;
  final List<SetRowData> rows;
  const SetsPage({super.key, required this.title, required this.rows});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: topBar(context, title), body: SetsList(rows: rows));
}

/// Learning Material tile, like the one on the Free Sets tab; opens the PDFs on their own page.
class RowsTile extends StatelessWidget {
  final List<SetRowData> rows; // PDFs
  const RowsTile({super.key, required this.rows});

  @override
  Widget build(BuildContext context) => EntryTile(
        title: 'Learning Material',
        subtitle: '${rows.length} PDF${rows.length == 1 ? '' : 's'}',
        subtitleIcon: Icons.picture_as_pdf_rounded,
        icon: Icons.menu_book_rounded,
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _PdfsPage(rows: rows))),
      );
}

class _PdfsPage extends StatelessWidget {
  final List<SetRowData> rows;
  const _PdfsPage({required this.rows});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: topBar(context, 'Learning Material'),
        body: ListView.separated(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.paddingOf(context).bottom),
          itemCount: rows.length,
          separatorBuilder: (_, _) => const SizedBox(height: 14),
          itemBuilder: (_, i) {
            final r = rows[i];
            return TestCard(title: r.title, meta: r.meta, icon: Icons.picture_as_pdf_rounded, trailing: r.trailing, onTap: r.onTap);
          },
        ),
      );
}

/// Sets listed under their folder names. Tapping a folder name hides or shows its sets.
class SetsList extends StatefulWidget {
  final List<SetRowData> rows;
  const SetsList({super.key, required this.rows});
  @override
  State<SetsList> createState() => _SetsListState();
}

class _SetsListState extends State<SetsList> {
  final _closed = <String>{}; // folders start expanded

  @override
  Widget build(BuildContext context) {
    // Flat list of the PDFs tile, folder names (String) and sets, so long packages build lazily.
    final pdfs = rowsOf(SetKind.pdf, widget.rows);
    final groups = groupRows([...rowsOf(SetKind.exam, widget.rows), ...rowsOf(SetKind.form, widget.rows)]); // exams on top
    final items = <Object>[
      if (pdfs.isNotEmpty) RowsTile(rows: pdfs),
      for (final e in groups.entries) ...[?e.key, if (!_closed.contains(e.key)) ...e.value],
    ];
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + MediaQuery.paddingOf(context).bottom),
      itemCount: items.length,
      itemBuilder: (c, i) => switch (items[i]) {
        final RowsTile t => Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: t),
        final SetRowData r => _row(c, r),
        final name => _folder(c, '$name', groups[name]!.length),
      },
    );
  }

  Widget _folder(BuildContext context, String name, int count) {
    final primary = Theme.of(context).colorScheme.primary;
    final open = !_closed.contains(name);
    return Padding(
      key: ValueKey('folder:$name'), // keeps the arrow animation with its folder when rows above come and go
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Semantics(
        button: true,
        expanded: open,
        child: InkWell(
          onTap: () => setState(() => open ? _closed.add(name) : _closed.remove(name)),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: primary.withValues(alpha: .45)))),
            child: Row(children: [
              Expanded(child: Text(name, style: TextStyle(fontSize: 23, height: 1.2, fontWeight: FontWeight.w700, color: primary))),
              const SizedBox(width: 10),
              Text('$count', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.pal.muted)),
              const SizedBox(width: 4),
              AnimatedRotation(
                turns: open ? .5 : 0,
                duration: const Duration(milliseconds: 180),
                child: const Icon(Icons.keyboard_arrow_down_rounded, size: 28, color: AppColors.goldDeep),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, SetRowData r) => InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: r.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 11),
          child: Row(children: [
            r.kind == SetKind.exam ? const ExamIcon(size: 42) : Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(gradient: AppColors.brandGradient, shape: BoxShape.circle),
              child: const Icon(Icons.assignment_outlined, size: 22, color: Colors.white),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: context.pal.text)),
                if (r.meta.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    r.meta,
                    style: r.strongMeta
                        ? TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).brightness == Brightness.dark ? AppColors.accent : AppColors.primaryLight,
                          )
                        : TextStyle(fontSize: 13, color: context.pal.muted),
                  ),
                ],
              ]),
            ),
            if (r.trailing != null) ...[const SizedBox(width: 10), r.trailing!],
          ]),
        ),
      );
}
