import 'dart:math';
import 'package:flutter/material.dart';

// ---------------------------------------------------------------- papers ----

class Paper {
  final String id, name;
  final Color base;
  const Paper(this.id, this.name, this.base);
}

const papers = <Paper>[
  Paper('white', 'White', Color(0xFFFFFFFF)),
  Paper('cream', 'Cream', Color(0xFFF4EDE0)),
  Paper('kraft', 'Kraft', Color(0xFFC9A97C)),
  Paper('grid', 'Grid', Color(0xFFF7F3EA)),
  Paper('lined', 'Lined', Color(0xFFFCFAF4)),
  Paper('dots', 'Dotted', Color(0xFFF1ECE2)),
  Paper('plaid', 'Plaid', Color(0xFF9C4A42)),
  Paper('gingham', 'Gingham', Color(0xFFE9EFE2)),
  Paper('stripes', 'Stripes', Color(0xFFF6E4DF)),
  Paper('blush', 'Blush', Color(0xFFF3D9D4)),
  Paper('sage', 'Sage', Color(0xFFCFD8C4)),
  Paper('sky', 'Sky', Color(0xFFD5E3EC)),
  Paper('dusk', 'Dusk', Color(0xFFF2C9B1)),
  Paper('night', 'Night', Color(0xFF232427)),
  Paper('charcoal', 'Charcoal', Color(0xFF1B1C1E)),
];

Paper paperOf(String id) => papers.firstWhere((p) => p.id == id, orElse: () => papers[1]);

/// Paints a paper. [unit] is the pattern cell size, so the same code serves
/// the full-size canvas (unit 54) and small swatches.
class PaperPainter extends CustomPainter {
  final String id;
  final double unit;
  const PaperPainter(this.id, {this.unit = 54});

  @override
  void paint(Canvas c, Size z) {
    final paper = paperOf(id);
    final r = Offset.zero & z;
    c.save();
    c.clipRect(r);
    c.drawRect(r, Paint()..color = paper.base);
    final u = unit;
    Paint ln(Color col, double w) => Paint()
      ..color = col
      ..strokeWidth = w;
    switch (id) {
      case 'kraft':
        final rnd = Random(3);
        final n = (z.width * z.height / (u * u) * 1.5).clamp(40, 6000).toInt();
        final p1 = Paint()..color = const Color(0x338A6A44);
        final p2 = Paint()..color = const Color(0x33FFF3DC);
        for (var i = 0; i < n; i++) {
          c.drawCircle(Offset(rnd.nextDouble() * z.width, rnd.nextDouble() * z.height), u * (.02 + rnd.nextDouble() * .05),
              i.isEven ? p1 : p2);
        }
      case 'grid':
        final p = ln(const Color(0x2E6B7C8C), max(1, u * .03));
        for (var x = u; x < z.width; x += u) {
          c.drawLine(Offset(x, 0), Offset(x, z.height), p);
        }
        for (var y = u; y < z.height; y += u) {
          c.drawLine(Offset(0, y), Offset(z.width, y), p);
        }
      case 'lined':
        final p = ln(const Color(0x555F8FB8), max(1, u * .035));
        for (var y = u * 1.5; y < z.height; y += u * 1.1) {
          c.drawLine(Offset(0, y), Offset(z.width, y), p);
        }
      case 'dots':
        final p = Paint()..color = const Color(0x40584F43);
        for (var x = u / 2; x < z.width; x += u) {
          for (var y = u / 2; y < z.height; y += u) {
            c.drawCircle(Offset(x, y), u * .06, p);
          }
        }
      case 'plaid':
        final a = Paint()..color = const Color(0x38FFFFFF);
        final b = Paint()..color = const Color(0x30000000);
        final t = ln(const Color(0x66F4EDE0), max(1, u * .05));
        final cell = u * 4;
        for (var x = 0.0; x < z.width; x += cell) {
          c.drawRect(Rect.fromLTWH(x, 0, cell * .35, z.height), a);
          c.drawRect(Rect.fromLTWH(x + cell * .55, 0, cell * .2, z.height), b);
          c.drawLine(Offset(x + cell * .9, 0), Offset(x + cell * .9, z.height), t);
        }
        for (var y = 0.0; y < z.height; y += cell) {
          c.drawRect(Rect.fromLTWH(0, y, z.width, cell * .35), a);
          c.drawRect(Rect.fromLTWH(0, y + cell * .55, z.width, cell * .2), b);
          c.drawLine(Offset(0, y + cell * .9), Offset(z.width, y + cell * .9), t);
        }
      case 'gingham':
        final p = Paint()..color = const Color(0x4D7C9A6B);
        for (var x = 0.0; x < z.width; x += u * 2) {
          c.drawRect(Rect.fromLTWH(x, 0, u, z.height), p);
        }
        for (var y = 0.0; y < z.height; y += u * 2) {
          c.drawRect(Rect.fromLTWH(0, y, z.width, u), p);
        }
      case 'stripes':
        final p = Paint()..color = const Color(0x59D98C7A);
        for (var x = 0.0; x < z.width; x += u * 1.5) {
          c.drawRect(Rect.fromLTWH(x, 0, u * .5, z.height), p);
        }
      case 'dusk':
        c.drawRect(
            r,
            Paint()
              ..shader = const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFC9B6D6), Color(0xFFF2C9B1), Color(0xFFF7E3C4)],
              ).createShader(r));
      case 'night':
        final rnd = Random(9);
        final n = (z.width * z.height / (u * u) * .35).clamp(12, 2500).toInt();
        for (var i = 0; i < n; i++) {
          c.drawCircle(Offset(rnd.nextDouble() * z.width, rnd.nextDouble() * z.height), u * (.02 + rnd.nextDouble() * .05),
              Paint()..color = Color.fromRGBO(243, 233, 205, .25 + rnd.nextDouble() * .6));
        }
    }
    c.restore();
  }

  @override
  bool shouldRepaint(PaperPainter o) => o.id != id || o.unit != unit;
}

// -------------------------------------------------------------- stickers ----

class StickerDef {
  final String kind;
  final double w, h;
  final int color;
  const StickerDef(this.kind, this.w, this.h, this.color);
}

const stickerGroups = <String, List<StickerDef>>{
  'Tapes & paper': [
    StickerDef('tape', 420, 90, 0xFFE9D7A8),
    StickerDef('tape_stripe', 420, 90, 0xFFC97B63),
    StickerDef('tape_dot', 420, 90, 0xFFF3D9D4),
    StickerDef('tape_grid', 420, 90, 0xFFA9BFA0),
    StickerDef('tape', 420, 90, 0xFF8FA9BE),
    StickerDef('torn', 600, 160, 0xFFF4EDE0),
    StickerDef('torn', 600, 160, 0xFFC9A97C),
    StickerDef('label', 360, 160, 0xFFFDFBF5),
    StickerDef('stamp', 240, 280, 0xFFF4EDE0),
    StickerDef('pin', 120, 240, 0xFFC9584C),
  ],
  'Leaves & flowers': [
    StickerDef('flower', 240, 240, 0xFFD98C7A),
    StickerDef('flower', 240, 240, 0xFFF3D9D4),
    StickerDef('daisy', 240, 240, 0xFFFDFBF5),
    StickerDef('tulip', 200, 320, 0xFFE2A4A0),
    StickerDef('leaf', 180, 300, 0xFF6F8560),
    StickerDef('leaf', 180, 300, 0xFFB98A4E),
    StickerDef('branch', 200, 360, 0xFF55704A),
    StickerDef('sprig', 200, 320, 0xFFB5463C),
    StickerDef('flower', 240, 240, 0xFFB7A3D0),
    StickerDef('daisy', 240, 240, 0xFFF2DFA6),
  ],
  'Doodles': [
    StickerDef('heart', 240, 240, 0xFFC9584C),
    StickerDef('star', 240, 240, 0xFFD1B27A),
    StickerDef('sparkle', 240, 240, 0xFFF2DFA6),
    StickerDef('sun', 240, 240, 0xFFE9B44C),
    StickerDef('moon', 240, 240, 0xFFF2DFA6),
    StickerDef('cloud', 320, 200, 0xFFFFFFFF),
    StickerDef('bow', 300, 220, 0xFF9C2F3A),
    StickerDef('arrow', 300, 200, 0xFF1B1C1E),
    StickerDef('scribble', 300, 220, 0xFF1B1C1E),
    StickerDef('heart', 240, 240, 0xFFF3D9D4),
  ],
};

const emojiStickers = [
  '🌸', '🌷', '🌻', '🌹', '🌿', '🍃', '🍂', '🍁', '🌱', '🌼', '🪻', '🌺',
  '🦋', '🐚', '⭐', '✨', '🎀', '💌', '📌', '📎', '🕊️', '☁️', '🌙', '☀️',
  '🍓', '🍒', '☕', '🎞️', '📷', '🧸', '🎈', '🎂', '💍', '✈️', '🗺️', '🏖️',
];

const shapeDefs = <StickerDef>[
  StickerDef('rect', 300, 300, 0xFFD9D4C9),
  StickerDef('rrect', 300, 300, 0xFFD9D4C9),
  StickerDef('circle', 300, 300, 0xFFD9D4C9),
  StickerDef('triangle', 300, 300, 0xFFD9D4C9),
  StickerDef('diamond', 300, 300, 0xFFD9D4C9),
  StickerDef('pentagon', 300, 300, 0xFFD9D4C9),
  StickerDef('hexagon', 300, 300, 0xFFD9D4C9),
  StickerDef('semicircle', 300, 150, 0xFFD9D4C9),
  StickerDef('ring', 300, 300, 0xFFD9D4C9),
  StickerDef('line', 420, 12, 0xFFD9D4C9),
  StickerDef('heart', 240, 240, 0xFFD9D4C9),
  StickerDef('star', 240, 240, 0xFFD9D4C9),
];

class KindPainter extends CustomPainter {
  final String kind;
  final Color color;
  const KindPainter(this.kind, this.color);
  @override
  void paint(Canvas canvas, Size size) => drawKind(canvas, size, kind, color);
  @override
  bool shouldRepaint(KindPainter o) => o.kind != kind || o.color != color;
}

Path _poly(Size z, int n, [double rot = -pi / 2]) {
  final p = Path();
  for (var i = 0; i < n; i++) {
    final a = rot + i * 2 * pi / n;
    final pt = Offset(z.width / 2 + cos(a) * z.width / 2, z.height / 2 + sin(a) * z.height / 2);
    i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
  }
  return p..close();
}

Path _tape(double w, double h) {
  final t = h / 6;
  final p = Path()..moveTo(t, 0);
  p.lineTo(w - t, 0);
  for (var i = 1; i <= 6; i++) {
    p.lineTo(i.isOdd ? w : w - t, i * h / 6);
  }
  p.lineTo(t, h);
  for (var i = 5; i >= 0; i--) {
    p.lineTo(i.isOdd ? 0 : t, i * h / 6);
  }
  return p..close();
}

const _green = Color(0xFF6F8560);
const _yolk = Color(0xFFF0C25A);

void drawKind(Canvas c, Size z, String kind, Color col) {
  final w = z.width, h = z.height;
  final fill = Paint()
    ..color = col
    ..isAntiAlias = true;
  final dark = Color.lerp(col, Colors.black, .28)!;
  Paint stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  switch (kind) {
    case 'rect':
      c.drawRect(Offset.zero & z, fill);
    case 'rrect':
      c.drawRRect(RRect.fromRectAndRadius(Offset.zero & z, Radius.circular(w * .16)), fill);
    case 'circle':
      c.drawOval(Offset.zero & z, fill);
    case 'ring':
      c.drawOval(Rect.fromLTWH(w * .06, h * .06, w * .88, h * .88), stroke(col, w * .1));
    case 'triangle':
      c.drawPath(_poly(z, 3), fill);
    case 'diamond':
      c.drawPath(_poly(z, 4), fill);
    case 'pentagon':
      c.drawPath(_poly(z, 5), fill);
    case 'hexagon':
      c.drawPath(_poly(z, 6, 0), fill);
    case 'semicircle':
      c.drawPath(Path()..addArc(Rect.fromLTWH(0, 0, w, h * 2), pi, pi)..close(), fill);
    case 'line':
      c.drawRRect(RRect.fromRectAndRadius(Offset.zero & z, Radius.circular(h / 2)), fill);

    case 'tape' || 'tape_stripe' || 'tape_dot' || 'tape_grid':
      final path = _tape(w, h);
      c.drawPath(path, Paint()..color = col.withValues(alpha: .86));
      c.save();
      c.clipPath(path);
      if (kind == 'tape_stripe') {
        final p = stroke(Colors.white.withValues(alpha: .42), h * .14)..strokeCap = StrokeCap.butt;
        for (var x = -h; x < w; x += h * .5) {
          c.drawLine(Offset(x, h), Offset(x + h, 0), p);
        }
      } else if (kind == 'tape_dot') {
        final p = Paint()..color = Colors.white.withValues(alpha: .6);
        var row = 0;
        for (var y = h * .25; y < h; y += h * .5, row++) {
          for (var x = h * (row.isEven ? .3 : .55); x < w; x += h * .5) {
            c.drawCircle(Offset(x, y), h * .08, p);
          }
        }
      } else if (kind == 'tape_grid') {
        final p = stroke(Colors.white.withValues(alpha: .5), h * .03);
        for (var x = h * .25; x < w; x += h * .25) {
          c.drawLine(Offset(x, 0), Offset(x, h), p);
        }
        for (var y = h * .25; y < h; y += h * .25) {
          c.drawLine(Offset(0, y), Offset(w, y), p);
        }
      }
      c.restore();

    case 'torn':
      final rnd = Random(11);
      final path = Path()..moveTo(0, h * .08);
      const n = 36;
      for (var i = 1; i <= n; i++) {
        path.lineTo(w * i / n, h * .12 * rnd.nextDouble());
      }
      for (var i = n; i >= 0; i--) {
        path.lineTo(w * i / n, h - h * .12 * rnd.nextDouble());
      }
      path.close();
      c.drawShadow(path, Colors.black, 5, false);
      c.drawPath(path, fill);

    case 'label':
      final path = Path()
        ..fillType = PathFillType.evenOdd
        ..moveTo(h * .3, 0)
        ..lineTo(w, 0)
        ..lineTo(w, h)
        ..lineTo(h * .3, h)
        ..lineTo(0, h * .7)
        ..lineTo(0, h * .3)
        ..close()
        ..addOval(Rect.fromCircle(center: Offset(h * .3, h * .5), radius: h * .09));
      c.drawShadow(path, Colors.black, 4, false);
      c.drawPath(path, fill);
      c.drawRect(Rect.fromLTRB(h * .55, h * .14, w - h * .14, h * .86), stroke(dark.withValues(alpha: .35), h * .015));

    case 'stamp':
      var path = Path()..addRect(Offset.zero & z);
      final holes = Path();
      final r = w * .045;
      for (var x = 0.0; x <= w + 1; x += w / 8) {
        holes.addOval(Rect.fromCircle(center: Offset(x, 0), radius: r));
        holes.addOval(Rect.fromCircle(center: Offset(x, h), radius: r));
      }
      final rows = (h / (w / 8)).round();
      for (var i = 0; i <= rows; i++) {
        holes.addOval(Rect.fromCircle(center: Offset(0, h * i / rows), radius: r));
        holes.addOval(Rect.fromCircle(center: Offset(w, h * i / rows), radius: r));
      }
      path = Path.combine(PathOperation.difference, path, holes);
      c.drawShadow(path, Colors.black, 4, false);
      c.drawPath(path, fill);
      c.drawRect(Rect.fromLTRB(w * .14, w * .14, w * .86, h - w * .14), stroke(dark.withValues(alpha: .45), w * .012));

    case 'pin':
      c.drawLine(Offset(w / 2, h * .4), Offset(w / 2, h * .98), stroke(const Color(0xFF8E9096), w * .06));
      c.drawCircle(Offset(w / 2 + w * .03, h * .27 + w * .04), w * .36, Paint()..color = Colors.black26);
      c.drawCircle(Offset(w / 2, h * .25), w * .36, fill);
      c.drawCircle(Offset(w * .4, h * .2), w * .1, Paint()..color = Colors.white54);

    case 'flower' || 'daisy':
      final petals = kind == 'flower' ? 5 : 12;
      final r = w / 2;
      final rect = kind == 'flower'
          ? Rect.fromCenter(center: Offset(0, -r * .55), width: r * .66, height: r * .9)
          : Rect.fromCenter(center: Offset(0, -r * .58), width: r * .27, height: r * .82);
      final edge = stroke(dark.withValues(alpha: .25), w * .008);
      for (var i = 0; i < petals; i++) {
        c.save();
        c.translate(w / 2, h / 2);
        c.rotate(i * 2 * pi / petals);
        c.drawOval(rect, fill);
        c.drawOval(rect, edge);
        c.restore();
      }
      c.drawCircle(Offset(w / 2, h / 2), r * .24, Paint()..color = _yolk);
      c.drawCircle(Offset(w / 2, h / 2), r * .24, stroke(const Color(0x55A8742A), w * .01));

    case 'tulip':
      c.drawLine(Offset(w / 2, h * .45), Offset(w / 2, h * .98), stroke(_green, w * .05));
      c.drawPath(
          Path()
            ..moveTo(w / 2, h * .92)
            ..quadraticBezierTo(w * .05, h * .8, w * .12, h * .52)
            ..quadraticBezierTo(w * .42, h * .68, w / 2, h * .92),
          Paint()..color = _green);
      c.drawPath(
          Path()
            ..moveTo(w * .22, h * .1)
            ..quadraticBezierTo(w * .12, h * .5, w * .5, h * .52)
            ..quadraticBezierTo(w * .88, h * .5, w * .78, h * .1)
            ..lineTo(w * .63, h * .26)
            ..lineTo(w * .5, h * .04)
            ..lineTo(w * .37, h * .26)
            ..close(),
          fill);

    case 'leaf':
      final path = Path()
        ..moveTo(w * .5, h * .02)
        ..quadraticBezierTo(w * 1.05, h * .45, w * .5, h * .94)
        ..quadraticBezierTo(-w * .05, h * .45, w * .5, h * .02);
      c.drawPath(path, fill);
      final v = stroke(dark, w * .025);
      c.drawLine(Offset(w * .5, h * .1), Offset(w * .5, h), v);
      for (var i = 0; i < 4; i++) {
        final y = h * (.3 + i * .14);
        c.drawLine(Offset(w * .5, y + h * .08), Offset(w * .72, y), v..strokeWidth = w * .015);
        c.drawLine(Offset(w * .5, y + h * .08), Offset(w * .28, y), v);
      }

    case 'branch':
      c.drawPath(
          Path()
            ..moveTo(w * .5, h)
            ..quadraticBezierTo(w * .56, h * .5, w * .5, h * .12),
          stroke(dark, w * .035));
      for (var i = 0; i < 6; i++) {
        c.save();
        c.translate(w * .52, h * (.86 - i * .13));
        c.rotate(i.isEven ? pi + .6 : -.6);
        c.drawOval(Rect.fromLTWH(0, -w * .08, w * .42, w * .16), fill);
        c.restore();
      }
      c.save();
      c.translate(w * .5, h * .14);
      c.rotate(-pi / 2);
      c.drawOval(Rect.fromLTWH(0, -w * .08, w * .4, w * .16), fill);
      c.restore();

    case 'sprig':
      final stem = stroke(const Color(0xFF8A6F55), w * .03);
      c.drawLine(Offset(w * .5, h), Offset(w * .5, h * .1), stem);
      c.drawCircle(Offset(w * .5, h * .08), w * .08, fill);
      for (var i = 0; i < 5; i++) {
        final y = h * (.82 - i * .15);
        final dx = (i.isEven ? -1 : 1) * w * .3;
        c.drawLine(Offset(w * .5, y), Offset(w * .5 + dx, y - h * .08), stem);
        c.drawCircle(Offset(w * .5 + dx, y - h * .08), w * .085, fill);
        c.drawCircle(Offset(w * .5 + dx - w * .025, y - h * .09), w * .025, Paint()..color = Colors.white38);
      }

    case 'heart':
      c.drawPath(
          Path()
            ..moveTo(w / 2, h * .94)
            ..cubicTo(-w * .2, h * .5, w * .1, -h * .08, w / 2, h * .26)
            ..cubicTo(w * .9, -h * .08, w * 1.2, h * .5, w / 2, h * .94),
          fill);

    case 'star':
      final p = Path();
      for (var i = 0; i < 10; i++) {
        final r = i.isEven ? .46 : .21;
        final a = -pi / 2 + i * pi / 5;
        final pt = Offset(w / 2 + cos(a) * w * r, h / 2 + sin(a) * h * r);
        i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
      }
      p.close();
      c.drawPath(p, fill);
      c.drawPath(p, stroke(col, w * .07));

    case 'sparkle':
      c.drawPath(
          Path()
            ..moveTo(w / 2, 0)
            ..quadraticBezierTo(w * .56, h * .44, w, h / 2)
            ..quadraticBezierTo(w * .56, h * .56, w / 2, h)
            ..quadraticBezierTo(w * .44, h * .56, 0, h / 2)
            ..quadraticBezierTo(w * .44, h * .44, w / 2, 0),
          fill);

    case 'sun':
      c.drawCircle(Offset(w / 2, h / 2), w * .25, fill);
      final ray = stroke(col, w * .05);
      for (var i = 0; i < 10; i++) {
        final a = i * 2 * pi / 10;
        c.drawLine(Offset(w / 2 + cos(a) * w * .34, h / 2 + sin(a) * w * .34),
            Offset(w / 2 + cos(a) * w * .46, h / 2 + sin(a) * w * .46), ray);
      }

    case 'moon':
      c.drawPath(
          Path.combine(
            PathOperation.difference,
            Path()..addOval(Rect.fromLTWH(w * .05, h * .05, w * .9, h * .9)),
            Path()..addOval(Rect.fromLTWH(w * .32, -h * .05, w * .8, h * .8)),
          ),
          fill);

    case 'cloud':
      final p = Path()
        ..addOval(Rect.fromLTWH(w * .05, h * .4, w * .4, h * .55))
        ..addOval(Rect.fromLTWH(w * .25, h * .08, w * .45, h * .8))
        ..addOval(Rect.fromLTWH(w * .55, h * .35, w * .4, h * .6))
        ..addRect(Rect.fromLTWH(w * .25, h * .6, w * .5, h * .35));
      c.drawPath(p, fill);

    case 'bow':
      final knot = Offset(w / 2, h * .38);
      for (final s in [-1.0, 1.0]) {
        final loop = Path()
          ..moveTo(knot.dx, knot.dy)
          ..cubicTo(knot.dx + s * w * .2, -h * .12, knot.dx + s * w * .56, h * .02, knot.dx + s * w * .46, h * .4)
          ..cubicTo(knot.dx + s * w * .5, h * .72, knot.dx + s * w * .16, h * .62, knot.dx, knot.dy);
        c.drawPath(loop, fill);
        c.drawPath(loop, stroke(dark, w * .012));
        final tail = Path()
          ..moveTo(knot.dx, knot.dy)
          ..lineTo(knot.dx + s * w * .3, h * .98)
          ..lineTo(knot.dx + s * w * .16, h * .86)
          ..lineTo(knot.dx + s * w * .08, h * .98)
          ..close();
        c.drawPath(tail, fill);
      }
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: knot, width: w * .14, height: h * .2), Radius.circular(w * .04)),
          Paint()..color = dark);

    case 'arrow':
      final p = stroke(col, w * .035);
      c.drawPath(
          Path()
            ..moveTo(w * .05, h * .8)
            ..quadraticBezierTo(w * .4, h * .05, w * .9, h * .35),
          p);
      c.drawPath(
          Path()
            ..moveTo(w * .72, h * .2)
            ..lineTo(w * .92, h * .36)
            ..lineTo(w * .7, h * .52),
          p);

    case 'scribble':
      final p = stroke(col, w * .022);
      c.save();
      c.translate(w / 2, h / 2);
      c.rotate(-.08);
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: w * .9, height: h * .8), p);
      c.rotate(.14);
      c.drawOval(Rect.fromCenter(center: Offset(w * .01, h * .02), width: w * .84, height: h * .86), p);
      c.restore();
  }
}
