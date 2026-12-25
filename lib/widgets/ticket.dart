import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

const ticketGold = Color(0xFFF5B83D);
const ticketGoldDeep = Color(0xFFD9901A);
const ticketGoldGradient = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFE07A), ticketGold]);

const ticketSkyGradient = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFB5CEF7), AppColors.accent]);
const ticketBlue = Color(0xFF1E3F85); // titles: bluer than body text
const _redGradient = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFE53935), Color(0xFFC62828)]);

/// Ticket-shaped card: [body] on top, [stub] below a dashed perforation. Without a [stub] it is a plain rounded card.
class TicketCard extends StatelessWidget {
  final Widget body;
  final Widget? stub;
  final double stubHeight;
  final Color? outline;
  final bool strong; // straight sides (no notches) and no decorative ring
  const TicketCard({super.key, required this.body, this.stub, this.stubHeight = 88, this.outline, this.strong = false});

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final cut = stub == null ? null : stubHeight;
    final notchAt = strong ? null : cut;
    return PhysicalShape(
      clipper: _TicketClipper(notchAt),
      clipBehavior: Clip.antiAlias,
      color: pal.surface,
      elevation: 5,
      shadowColor: AppColors.primary.withValues(alpha: .35),
      child: CustomPaint(
        foregroundPainter: _TicketPainter(outline: outline ?? ticketGoldDeep, dash: ticketGoldDeep, stub: cut, notchAt: notchAt, width: 2.6),
        child: Stack(children: [
          Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [pal.surface, pal.primarySoft])))),
          // dotted texture fading in from the top-right corner
          const Positioned(right: 0, top: 0, width: 170, height: 120, child: CustomPaint(painter: _DotGrid(ticketGold))),
          // decorative ring and disc
          if (!strong) Positioned(right: -60, top: -70, child: Container(width: 190, height: 190, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: ticketGold.withValues(alpha: .35), width: 1.5)))),
          Positioned(right: -30, top: -40, child: Container(width: 130, height: 130, decoration: BoxDecoration(shape: BoxShape.circle, color: ticketGold.withValues(alpha: .10)))),
          // above the background, so ink and pills on it stay visible
          Material(
            type: MaterialType.transparency,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              body,
              if (stub != null) Container(height: stubHeight, color: ticketGold.withValues(alpha: .08), padding: const EdgeInsets.symmetric(horizontal: 18), child: stub),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Small gold label at the top of a ticket.
class TicketTag extends StatelessWidget {
  final IconData icon;
  final String text;
  final double letterSpacing, size;
  final bool red; // white on red instead of navy on gold
  const TicketTag({super.key, required this.icon, required this.text, this.letterSpacing = .4, this.size = 10.5, this.red = false});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
        decoration: BoxDecoration(gradient: red ? _redGradient : ticketGoldGradient, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: size + 1.5, color: red ? Colors.white : AppColors.primary),
          const SizedBox(width: 5),
          Text(text, style: TextStyle(color: red ? Colors.white : AppColors.primary, fontSize: size, fontWeight: FontWeight.w800, letterSpacing: letterSpacing)),
        ]),
      );
}

/// Icon in a gold medallion.
class TicketMedallion extends StatelessWidget {
  final IconData icon;
  const TicketMedallion({super.key, required this.icon});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: ticketGold.withValues(alpha: .7), width: 1.2)),
        child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: ticketGoldGradient,
            boxShadow: [BoxShadow(color: ticketGold.withValues(alpha: .45), blurRadius: 16, offset: const Offset(0, 4))],
          ),
          child: Icon(icon, color: AppColors.primary, size: 27),
        ),
      );
}

/// Rounded ticket with half-circle notches on both sides where the stub starts.
class _TicketClipper extends CustomClipper<Path> {
  final double? stub; // null: no notches
  const _TicketClipper(this.stub);
  static const notch = 11.0;
  static Path shape(Size s, double? stub) {
    final card = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(24)));
    if (stub == null) return card;
    final y = s.height - stub;
    final cuts = Path()
      ..addOval(Rect.fromCircle(center: Offset(0, y), radius: notch))
      ..addOval(Rect.fromCircle(center: Offset(s.width, y), radius: notch));
    return Path.combine(PathOperation.difference, card, cuts);
  }

  @override
  Path getClip(Size size) => shape(size, stub);
  @override
  bool shouldReclip(_TicketClipper oldClipper) => oldClipper.stub != stub;
}

/// Hairline outline plus the dashed perforation between body and stub.
class _TicketPainter extends CustomPainter {
  final Color outline, dash;
  final double? stub; // null: no perforation
  final double? notchAt; // null: straight sides
  final double width; // half of it is clipped off at the card's edge
  const _TicketPainter({required this.outline, required this.dash, required this.stub, required this.notchAt, required this.width});
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      _TicketClipper.shape(size, notchAt),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = outline,
    );
    if (stub == null) return;
    final y = size.height - stub!;
    final line = Paint()
      ..color = dash
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (var x = _TicketClipper.notch + 8; x < size.width - _TicketClipper.notch - 8; x += 10) {
      canvas.drawLine(Offset(x, y), Offset(x + 4, y), line);
    }
  }

  @override
  bool shouldRepaint(_TicketPainter oldDelegate) => oldDelegate.outline != outline || oldDelegate.dash != dash || oldDelegate.stub != stub || oldDelegate.notchAt != notchAt || oldDelegate.width != width;
}

/// Small dot grid that fades out towards the bottom-left.
class _DotGrid extends CustomPainter {
  final Color color;
  const _DotGrid(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint();
    for (var x = 6.0; x < size.width; x += 12) {
      for (var y = 6.0; y < size.height; y += 12) {
        final f = ((x / size.width) * (1 - y / size.height)).clamp(0.0, 1.0);
        p.color = color.withValues(alpha: .16 * f);
        canvas.drawCircle(Offset(x, y), 1.3, p);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGrid oldDelegate) => oldDelegate.color != color;
}
