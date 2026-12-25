import 'dart:io';
import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import '../api/pdf_cache.dart';
import '../models.dart';
import '../state/auth_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/load_view.dart';
import '../widgets/set_card.dart';
import '../widgets/ui.dart';
import 'tests_tab.dart' show TestCard;

/// Shows an admin-uploaded PDF inside the app, opened from the local copy kept by [PdfCache].
class PdfScreen extends StatefulWidget {
  final AuthController auth;
  final PdfDoc doc;
  const PdfScreen({super.key, required this.auth, required this.doc});
  @override
  State<PdfScreen> createState() => _PdfScreenState();
}

class _PdfScreenState extends State<PdfScreen> {
  late Future<File> _file = _load();

  // joins the download the list screen already started, if any
  Future<File> _load() => PdfCache.get(widget.auth.api, widget.auth.api.absolute(widget.doc.url)!);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: topBar(context, widget.doc.title, titleSize: 16),
      body: FutureBuilder<File>(
        future: _file,
        builder: (c, snap) {
          if (snap.hasError) return _error(c);
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          return PdfViewer.file(
            snap.data!.path,
            key: ValueKey(snap.data!.path),
            params: PdfViewerParams(errorBannerBuilder: (c, error, stack, ref) => _error(c)),
          );
        },
      ),
    );
  }

  Widget _error(BuildContext c) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.cloud_off, size: 48, color: c.pal.muted),
            const SizedBox(height: 12),
            Text('Could not open this PDF.', style: TextStyle(color: c.pal.muted)),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: () => setState(() => _file = _load()), child: const Text('Retry')),
          ]),
        ),
      );
}

/// Row for a category's PDF among its sets; opens [PdfScreen].
SetRowData pdfRow(NavigatorState nav, AuthController auth, PdfDoc d) => SetRowData(
      kind: SetKind.pdf,
      title: d.title,
      meta: 'PDF · ${d.sizeLabel}',
      trailing: const Icon(Icons.chevron_right_rounded, size: 30, color: AppColors.goldDeep),
      onTap: () => nav.push(MaterialPageRoute(builder: (_) => PdfScreen(auth: auth, doc: d))),
    );

/// The two PDF groups the admin can upload to: (kind, tile/screen title).
const pdfKinds = [('learning', 'Learning Material'), ('interview', 'Interview Questions')];

/// Lists the admin-uploaded PDFs of one [kind]; tapping one opens [PdfScreen].
class PdfListScreen extends StatelessWidget {
  final AuthController auth;
  final String kind, title;
  const PdfListScreen({super.key, required this.auth, this.kind = 'learning', this.title = 'Learning Material'});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: topBar(context, title),
      body: LoadView<List<PdfDoc>>(
        load: () => auth.repo.pdfs().then((l) {
          final list = l.where((p) => p.kinds.contains(kind)).toList();
          // start downloading this list's PDFs now, so a tap opens them from disk
          for (final p in list) {
            PdfCache.prefetch(auth.api, auth.api.absolute(p.url)!);
          }
          return list;
        }),
        isEmpty: (l) => l.isEmpty,
        emptyTitle: 'No ${title.toLowerCase()} yet',
        emptyText: 'PDFs shared by JFT Sensei will appear here.',
        emptyIcon: Icons.picture_as_pdf_outlined,
        builder: (c, pdfs) => ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: pdfs.length,
          separatorBuilder: (_, _) => const SizedBox(height: 14),
          itemBuilder: (c, i) => TestCard(
            title: pdfs[i].title,
            meta: '',
            icon: Icons.picture_as_pdf_rounded,
            onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => PdfScreen(auth: auth, doc: pdfs[i]))),
          ),
        ),
      ),
    );
  }
}
