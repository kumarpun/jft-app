import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'ticket.dart';

/// Navy line drawing of a timed question paper and pencil on a golden circle, marking in-app exams.
class ExamIcon extends StatelessWidget {
  final double size;
  const ExamIcon({super.key, this.size = 48});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * .17),
        decoration: const BoxDecoration(gradient: ticketGoldGradient, shape: BoxShape.circle),
        child: const CustomPaint(painter: _ExamPainter()),
      );
}

class _ExamPainter extends CustomPainter {
  const _ExamPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // drawn on a 512 x 512 grid whose origin is at (27, 35)
    canvas.scale(size.width / 512);
    canvas.translate(-27, -35);
    final line = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 21
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    const corner = Radius.circular(30);

    // page outline, open at the clock, the pencil and two small gaps
    canvas.drawPath(
      Path()
        ..moveTo(48, 186)..lineTo(48, 117)..arcToPoint(const Offset(78, 87), radius: corner)..lineTo(155, 87)
        ..moveTo(303, 87)..lineTo(380, 87)..arcToPoint(const Offset(410, 117), radius: corner)..lineTo(410, 312)
        ..moveTo(410, 430)..lineTo(410, 509)..arcToPoint(const Offset(380, 539), radius: corner)..lineTo(336, 539)
        ..moveTo(289, 539)..lineTo(78, 539)..arcToPoint(const Offset(48, 509), radius: corner)..lineTo(48, 233),
      line,
    );

    // clock
    canvas.drawCircle(const Offset(229, 121), 78, line);
    canvas.drawPath(Path()..moveTo(229, 82)..lineTo(229, 121)..lineTo(260, 121), line);

    // heading, then two questions with a box each
    canvas.drawLine(const Offset(128, 254), const Offset(330, 254), line);
    for (final y in const [332.0, 432.0]) {
      canvas.drawRRect(RRect.fromLTRBR(128, y - 28, 183, y + 28, const Radius.circular(12)), line);
      canvas.drawLine(Offset(232, y - 23), Offset(330, y - 23), line);
      canvas.drawLine(Offset(232, y + 23), Offset(330, y + 23), line);
    }

    // pencil
    canvas.drawPath(
      Path()
        ..moveTo(374, 384)..lineTo(459, 220)..arcToPoint(const Offset(514, 249), radius: const Radius.circular(31))
        ..lineTo(427, 412)..lineTo(390, 438)..quadraticBezierTo(372, 446, 372, 428)..close()
        ..moveTo(374, 384)..lineTo(427, 412)
        ..moveTo(444, 252)..lineTo(497, 281),
      line,
    );
  }

  @override
  bool shouldRepaint(_ExamPainter old) => false;
}
