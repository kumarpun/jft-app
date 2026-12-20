import 'dart:async';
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

class TestsTab extends StatelessWidget {
  final AuthController auth;
  final VoidCallback onChanged;
  const TestsTab({super.key, required this.auth, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return LoadView<(List<TestSummary>, List<Announcement>, List<Opening>, List<PdfDoc>)>(
      load: _load,
      isEmpty: (r) => r.$1.isEmpty && r.$2.isEmpty && r.$3.isEmpty && r.$4.isEmpty,
      emptyTitle: 'No free sets right now',
      emptyText: 'Check Buy Packages for more sets.',
      emptyIcon: Icons.quiz_outlined,
      builder: (c, data) {
        final (tests, featured, openings, pdfs) = data;
        final groups = <String, List<TestSummary>>{};
        for (final t in tests) {
          groups.putIfAbsent(t.category.isEmpty ? 'General' : t.category, () => []).add(t);
        }
        return SearchHost(options: groups.keys.toList(), builder: (c, q, sel, box) {
        final names = groups.keys.where((n) => (sel == null || n == sel) && (q.isEmpty || n.toLowerCase().contains(q))).toList();
        // banners first, then the search box, then the category cards
        final no = openings.length; // opening-date cards come first
        final nb = (featured.isEmpty ? 0 : 1) + no;
        // one tile per PDF group that has files (Learning Material, Interview Questions), between the search box and the categories
        // hidden while searching or filtering, so only matching categories show
        final kinds = q.isNotEmpty || sel != null ? <(String, String)>[] : [for (final k in pdfKinds) if (pdfs.any((p) => p.kinds.contains(k.$1))) k];
        final np = kinds.length;
        final empty = names.isEmpty;
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: nb + 1 + np + (empty ? 1 : names.length),
          separatorBuilder: (_, _) => const SizedBox(height: 14),
          itemBuilder: (c, idx) {
            if (idx < no) return _OpeningCard(o: openings[idx]);
            if (idx < nb) return _FeaturedCarousel(auth: auth, items: featured);
            if (idx == nb) return box;
            if (idx <= nb + np) {
              final (kind, label) = kinds[idx - nb - 1];
              final n = pdfs.where((p) => p.kinds.contains(kind)).length;
              return _PdfGroupTile(
                title: label,
                count: n,
                icon: kind == 'interview' ? Icons.record_voice_over_rounded : Icons.menu_book_rounded,
                onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => PdfListScreen(auth: auth, kind: kind, title: label))),
              );
            }
            if (empty) return Padding(padding: const EdgeInsets.only(top: 24), child: Center(child: Text('No matching category.', style: TextStyle(color: c.pal.muted))));
            final i = idx - nb - 1 - np;
            return SetCard(
            heading: names[i],
            rows: [
              for (final t in groups[names[i]]!)
                SetRowData(
                  title: t.title,
                  group: t.folder,
                    meta: [if (!t.isForm) '${t.questionCount} questions', if (t.durationSeconds > 0) formatDuration(t.durationSeconds)].join(' · '),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (t.bestPercent != null) ...[
                      Pill('Best ${t.bestPercent}%', color: percentColor(t.bestPercent!), bg: t.bestPercent! >= 50 ? context.pal.okSoft : context.pal.dangerSoft),
                      const SizedBox(width: 6),
                    ],
                    Pill('Free', color: context.pal.muted, bg: context.pal.surface),
                  ]),
                  onTap: () => _open(c, t),
                ),
            ],
          );
          },
        );
        });
      },
    );
  }

  // Featured announcements show as banners above the free sets; a failure here must not hide the sets.
  Future<(List<TestSummary>, List<Announcement>, List<Opening>, List<PdfDoc>)> _load() async {
    final tests = auth.repo.freeTests();
    final featured = auth.repo.announcements().then((l) => l.where((a) => a.featured).toList()).catchError((_) => <Announcement>[]);
    final openings = auth.repo.openings().catchError((_) => <Opening>[]);
    final pdfs = auth.repo.pdfs().catchError((_) => <PdfDoc>[]); // older servers have no /pdfs
    return (await tests, await featured, await openings, await pdfs);
  }

  Future<void> _open(BuildContext c, TestSummary t) async {
    if (t.isForm) {
      await Navigator.push(c, MaterialPageRoute(builder: (_) => FormScreen(title: t.title, url: t.formUrl!, durationSeconds: t.durationSeconds)));
      return;
    }
    await Navigator.push(c, MaterialPageRoute(builder: (_) => TakeTestScreen(auth: auth, testId: t.id)));
    onChanged();
  }
}

/// Opening-date notice: title, date and a live countdown. Disappears when the day starts.
class _OpeningCard extends StatefulWidget {
  final Opening o;
  const _OpeningCard({required this.o});
  @override
  State<_OpeningCard> createState() => _OpeningCardState();
}

class _OpeningCardState extends State<_OpeningCard> {
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) => mounted ? setState(() {}) : null);
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  // Approximate BS calendar: anchored at 1 Mangsir 2083 = 17 Nov 2026, month lengths for 2083 / 2084.
  static const _bsMonths = ['बैशाख', 'जेठ', 'असार', 'श्रावण', 'भदौ', 'असोज', 'कार्तिक', 'मंसिर', 'पौष', 'माघ', 'फागुन', 'चैत'];
  static const _bsLen = {
    2083: [31, 31, 32, 32, 31, 30, 30, 30, 29, 30, 30, 29],
    2084: [31, 31, 32, 31, 31, 31, 30, 29, 30, 29, 30, 30],
  };
  static String _nepali(DateTime d) {
    var diff = DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(2026, 11, 17)).inDays; // days since 1 Mangsir 2083
    var y = 2083, m = 7;
    while (diff < 0 || diff >= _bsLen[y]![m]) {
      if (diff < 0) {
        m--;
        if (m < 0) { y--; m = 11; }
        if (!_bsLen.containsKey(y)) return '';
        diff += _bsLen[y]![m];
      } else {
        diff -= _bsLen[y]![m];
        m++;
        if (m > 11) { y++; m = 0; }
        if (!_bsLen.containsKey(y)) return '';
      }
    }
    const dig = ['०', '१', '२', '३', '४', '५', '६', '७', '८', '९'];
    final day = (diff + 1).toString().padLeft(2, '0').split('').map((c) => dig[int.parse(c)]).join();
    return '${_bsMonths[m]} $day';
  }

  static const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

  @override
  Widget build(BuildContext context) {
    final left = widget.o.date.difference(DateTime.now());
    if (left.inSeconds <= 0) return const SizedBox.shrink();
    String two(int n) => n.toString().padLeft(2, '0');
    Widget unit(String v, String l) => Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            ShaderMask(
              shaderCallback: (b) => _gold.createShader(b),
              child: Text(v, style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900, height: 1.05, fontFeatures: [FontFeature.tabularFigures()])),
            ),
            const SizedBox(height: 3),
            Text(l, style: const TextStyle(color: Colors.white60, fontSize: 9.5, fontWeight: FontWeight.w800, letterSpacing: 1.6)),
          ]),
        );
    Widget sep() => Container(
          width: 1,
          height: 40,
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_goldHi.withValues(alpha: 0), _goldHi.withValues(alpha: .55), _goldHi.withValues(alpha: 0)]),
          ),
        );
    final d = widget.o.date;
    return PhysicalShape(
      clipper: const _TicketClipper(),
      clipBehavior: Clip.antiAlias,
      color: AppColors.primary,
      elevation: 10,
      shadowColor: AppColors.primary.withValues(alpha: .6),
      child: CustomPaint(
        foregroundPainter: const _TicketPainter(),
        child: Stack(children: [
          Positioned.fill(child: Container(decoration: const BoxDecoration(gradient: AppColors.heroGradient))),
          // dotted texture fading in from the top-right corner
          const Positioned(right: 0, top: 0, width: 170, height: 120, child: CustomPaint(painter: _DotGrid())),
          // decorative rings
          Positioned(right: -60, top: -70, child: Container(width: 190, height: 190, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _goldHi.withValues(alpha: .10), width: 1.5)))),
          Positioned(right: -30, top: -40, child: Container(width: 130, height: 130, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: .05)))),
          // diagonal light streak
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: const Alignment(-1, -1),
                    end: const Alignment(1, 1),
                    stops: const [.25, .38, .5],
                    colors: [Colors.white.withValues(alpha: 0), Colors.white.withValues(alpha: .07), Colors.white.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
                      decoration: BoxDecoration(
                        color: _goldHi.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _goldHi.withValues(alpha: .45)),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.auto_awesome_rounded, size: 12, color: _goldHi),
                        const SizedBox(width: 5),
                        Text('OPENING SOON', style: TextStyle(color: _goldHi, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
                      ]),
                    ),
                    const SizedBox(height: 10),
                    Text(widget.o.label, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900, height: 1.2, letterSpacing: .2)),
                    const SizedBox(height: 6),
                    Row(children: [
                      Icon(Icons.calendar_today_rounded, size: 13, color: _goldHi),
                      const SizedBox(width: 6),
                      Flexible(child: Text('${d.day} ${_months[d.month - 1]} ${d.year}  ·  ${_nepali(d)}', style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600))),
                    ]),
                  ]),
                ),
                const SizedBox(width: 12),
                // megaphone in a gold medallion
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: _goldHi.withValues(alpha: .35), width: 1.2),
                  ),
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: _gold,
                      boxShadow: [BoxShadow(color: _goldLo.withValues(alpha: .55), blurRadius: 16, offset: const Offset(0, 4))],
                    ),
                    child: const Icon(Icons.campaign_rounded, color: Color(0xFF0F2A5C), size: 27),
                  ),
                ),
              ]),
            ),
            // ticket stub: countdown below the perforation
            Container(
              height: _TicketClipper.stub,
              color: Colors.black.withValues(alpha: .18),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(children: [
                unit('${left.inDays}', 'DAYS'),
                sep(),
                unit(two(left.inHours % 24), 'HOURS'),
                sep(),
                unit(two(left.inMinutes % 60), 'MINUTES'),
              ]),
            ),
          ]),
        ]),
      ),
    );
  }
}

const _goldHi = Color(0xFFFFD98A);
const _goldLo = Color(0xFFE0A33A);
const _gold = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFE7B0), _goldHi, _goldLo]);

/// Rounded ticket with half-circle notches on both sides where the stub starts.
class _TicketClipper extends CustomClipper<Path> {
  const _TicketClipper();
  static const stub = 88.0;
  static const notch = 11.0;
  static Path shape(Size s) {
    final y = s.height - stub;
    final card = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(24)));
    final cuts = Path()
      ..addOval(Rect.fromCircle(center: Offset(0, y), radius: notch))
      ..addOval(Rect.fromCircle(center: Offset(s.width, y), radius: notch));
    return Path.combine(PathOperation.difference, card, cuts);
  }

  @override
  Path getClip(Size size) => shape(size);
  @override
  bool shouldReclip(_TicketClipper oldClipper) => false;
}

/// Gold hairline outline plus the dashed perforation between body and stub.
class _TicketPainter extends CustomPainter {
  const _TicketPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      _TicketClipper.shape(size),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = _goldHi.withValues(alpha: .28),
    );
    final y = size.height - _TicketClipper.stub;
    final dash = Paint()
      ..color = _goldHi.withValues(alpha: .45)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (var x = _TicketClipper.notch + 8; x < size.width - _TicketClipper.notch - 8; x += 10) {
      canvas.drawLine(Offset(x, y), Offset(x + 4, y), dash);
    }
  }

  @override
  bool shouldRepaint(_TicketPainter oldDelegate) => false;
}

/// Small dot grid that fades out towards the bottom-left.
class _DotGrid extends CustomPainter {
  const _DotGrid();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint();
    for (var x = 6.0; x < size.width; x += 12) {
      for (var y = 6.0; y < size.height; y += 12) {
        final f = ((x / size.width) * (1 - y / size.height)).clamp(0.0, 1.0);
        p.color = Colors.white.withValues(alpha: .16 * f);
        canvas.drawCircle(Offset(x, y), 1.3, p);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGrid oldDelegate) => false;
}

/// One featured item shows as a banner; several slide as an auto-advancing carousel with dots.
class _FeaturedCarousel extends StatefulWidget {
  final AuthController auth;
  final List<Announcement> items;
  const _FeaturedCarousel({required this.auth, required this.items});
  @override
  State<_FeaturedCarousel> createState() => _FeaturedCarouselState();
}

class _FeaturedCarouselState extends State<_FeaturedCarousel> {
  final _ctrl = PageController();
  Timer? _timer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    if (widget.items.length > 1) {
      _timer = Timer.periodic(const Duration(seconds: 5), (_) {
        if (!_ctrl.hasClients) return;
        _ctrl.animateToPage((_page + 1) % widget.items.length, duration: const Duration(milliseconds: 450), curve: Curves.easeInOut);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    if (items.length == 1) return _FeaturedBanner(auth: widget.auth, a: items.first);
    final hasImage = items.any((a) => (a.imageUrl ?? '').isNotEmpty);
    final primary = Theme.of(context).colorScheme.primary;
    return Column(children: [
      AspectRatio(
        aspectRatio: hasImage ? 16 / 9 : 21 / 9,
        child: PageView.builder(
          controller: _ctrl,
          itemCount: items.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (c, i) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: _FeaturedBanner(auth: widget.auth, a: items[i]),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < items.length; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == _page ? 18 : 7,
            height: 7,
            decoration: BoxDecoration(color: i == _page ? primary : primary.withValues(alpha: .25), borderRadius: BorderRadius.circular(4)),
          ),
      ]),
    ]);
  }
}

class _FeaturedBanner extends StatelessWidget {
  final AuthController auth;
  final Announcement a;
  const _FeaturedBanner({required this.auth, required this.a});

  Widget _image(BoxFit fit) {
    final abs = auth.api.absolute(a.imageUrl);
    if (abs == null) return const SizedBox.shrink();
    return Image.network(
      abs,
      headers: auth.api.needsAuth(abs) ? auth.api.authHeaders : null,
      fit: fit,
      loadingBuilder: (c, child, p) => p == null ? child : const Center(child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
      errorBuilder: (c, e, s) => const SizedBox.shrink(),
    );
  }

  void _open(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (d) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (a.imageUrl != null) _image(BoxFit.fitWidth),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(a.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  if (a.body.isNotEmpty) ...[const SizedBox(height: 8), Text(a.body, style: const TextStyle(height: 1.4))],
                ]),
              ),
            ]),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: Material(
              color: Colors.black.withValues(alpha: .55),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.pop(d),
                child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.close_rounded, color: Colors.white, size: 22)),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = (a.imageUrl ?? '').isNotEmpty;
    return GestureDetector(
      onTap: () => _open(context),
      child: Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), boxShadow: AppColors.glow),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: AspectRatio(
            aspectRatio: hasImage ? 16 / 9 : 21 / 9,
            child: Stack(fit: StackFit.expand, children: [
              Container(decoration: const BoxDecoration(gradient: AppColors.heroGradient)),
              if (hasImage) _image(BoxFit.cover),
              // scrim so the title stays readable on any image
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [.45, 1],
                    colors: [Colors.transparent, const Color(0xFF040C20).withValues(alpha: .88)],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(a.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, height: 1.2)),
                  if (a.body.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(a.body, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.3)),
                  ],
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Free-sets entry for an admin PDF group (learning material / interview questions).
class _PdfGroupTile extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final VoidCallback onTap;
  const _PdfGroupTile({required this.title, required this.count, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final r = BorderRadius.circular(22);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [context.pal.surface, context.pal.primarySoft]),
        borderRadius: r,
        border: Border.all(color: context.pal.border, width: 1.2),
        boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: .08), blurRadius: 14, offset: const Offset(0, 5))],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: r,
        child: InkWell(
          borderRadius: r,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Row(children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(gradient: AppColors.brandGradient, borderRadius: BorderRadius.circular(16), boxShadow: AppColors.softShadow),
                child: Icon(icon, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.pal.text, height: 1.2)),
                  const SizedBox(height: 3),
                  Row(children: [
                    Icon(Icons.picture_as_pdf_rounded, size: 14, color: context.pal.muted),
                    const SizedBox(width: 4),
                    Text('$count ${count == 1 ? 'set' : 'sets'}', style: TextStyle(color: context.pal.muted, fontSize: 12.5, fontWeight: FontWeight.w600)),
                  ]),
                ]),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: primary, size: 26),
            ]),
          ),
        ),
      ),
    );
  }
}

class TestCard extends StatelessWidget {
  final String title, description, category, meta;
  final int? best;
  final IconData icon;
  final VoidCallback onTap;
  const TestCard(
      {super.key, required this.title, this.description = '', this.category = '', required this.meta, this.best, this.icon = Icons.edit_note_rounded, required this.onTap});

  @override
  Widget build(BuildContext context) => LuxCard(
        onTap: onTap,
        child: Row(children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(gradient: AppColors.brandGradient, borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.pal.text)),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(description, style: TextStyle(color: context.pal.muted, fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
              if (category.isNotEmpty || meta.isNotEmpty || best != null) ...[
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  if (category.isNotEmpty) Pill(category),
                  if (meta.isNotEmpty) Text(meta, style: TextStyle(color: context.pal.muted, fontSize: 12.5)),
                  if (best != null)
                    Pill('Best $best%', color: percentColor(best!), bg: best! >= 50 ? context.pal.okSoft : context.pal.dangerSoft),
                ]),
              ],
            ]),
          ),
          Icon(Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.primary),
        ]),
      );
}
