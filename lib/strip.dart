import 'dart:io';
import 'package:flutter/material.dart';
import 'art.dart';
import 'models.dart';

TextStyle layerTextStyle(Layer l) => TextStyle(
      fontFamily: l.font,
      fontSize: 72,
      height: 1.2,
      color: Color(l.color),
      fontWeight: l.bold ? FontWeight.w700 : FontWeight.w400,
    );

TextAlign _align(Layer l) => const [TextAlign.left, TextAlign.center, TextAlign.right][l.align.clamp(0, 2)];

/// Unscaled size of a layer. Text is measured, everything else stores its size.
Size layerSize(Layer l) {
  if (l.type != LayerType.text) return Size(l.w, l.h);
  final tp = TextPainter(
    text: TextSpan(text: l.text.isEmpty ? ' ' : l.text, style: layerTextStyle(l)),
    textAlign: _align(l),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: l.w);
  return Size(tp.width.ceilToDouble() + 34, tp.height.ceilToDouble() + 24);
}

class LayerContent extends StatelessWidget {
  final Layer l;
  final bool thumb;
  const LayerContent(this.l, {super.key, this.thumb = false});

  @override
  Widget build(BuildContext context) {
    switch (l.type) {
      case LayerType.text:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Text(l.text, style: layerTextStyle(l), textAlign: _align(l)),
        );
      case LayerType.sticker:
        if (l.kind.startsWith('e:')) {
          return FittedBox(child: Text(l.kind.substring(2), style: const TextStyle(fontSize: 100, height: 1.15)));
        }
        return CustomPaint(painter: KindPainter(l.kind, Color(l.color)));
      case LayerType.photo:
        return _photo();
    }
  }

  Widget _photo() {
    final w = l.w;
    final img = Image.file(
      File(l.path),
      fit: BoxFit.cover,
      cacheWidth: thumb ? 240 : 1200,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => Container(
        color: const Color(0xFF3B3C41),
        alignment: Alignment.center,
        child: Icon(Icons.broken_image_rounded, color: Colors.white38, size: w * .2),
      ),
    );
    const shadow = [BoxShadow(color: Color(0x40000000), blurRadius: 26, offset: Offset(0, 12))];
    Widget bordered(EdgeInsets pad) => Container(
          decoration: const BoxDecoration(color: Color(0xFFFDFCF8), boxShadow: shadow),
          padding: pad,
          child: SizedBox.expand(child: img),
        );
    switch (l.frame) {
      case 'polaroid':
        return bordered(EdgeInsets.fromLTRB(w * .05, w * .05, w * .05, w * .2));
      case 'border':
        return bordered(EdgeInsets.all(w * .04));
      case 'rounded':
        return ClipRRect(borderRadius: BorderRadius.circular(w * .08), child: SizedBox.expand(child: img));
      case 'circle':
        return ClipOval(child: SizedBox.expand(child: img));
      case 'tape':
        return Stack(clipBehavior: Clip.none, fit: StackFit.expand, children: [
          bordered(EdgeInsets.all(w * .04)),
          Positioned(
            top: -w * .05,
            left: w * .3,
            width: w * .4,
            height: w * .1,
            child: Transform.rotate(angle: -.06, child: const CustomPaint(painter: KindPainter('tape', Color(0xFFE9D7A8)))),
          ),
        ]);
      default:
        return SizedBox.expand(child: img);
    }
  }
}

/// The whole scrapbook: paper plus every layer, at model resolution.
class StripView extends StatelessWidget {
  final Project p;
  final bool thumb;
  const StripView(this.p, {super.key, this.thumb = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: p.stripW,
      height: p.pageH,
      child: Stack(clipBehavior: Clip.hardEdge, children: [
        Positioned.fill(child: CustomPaint(painter: PaperPainter(p.paper))),
        for (final l in p.layers) _positioned(l),
      ]),
    );
  }

  Widget _positioned(Layer l) {
    final z = layerSize(l);
    return Positioned(
      left: l.x - z.width / 2,
      top: l.y - z.height / 2,
      width: z.width,
      height: z.height,
      child: Transform.rotate(
        angle: l.rotation,
        child: Transform.scale(
          scale: l.scale,
          child: Opacity(opacity: l.opacity.clamp(0, 1), child: LayerContent(l, thumb: thumb)),
        ),
      ),
    );
  }
}

/// First page of a project, scaled to fit whatever box it is given.
class ProjectPreview extends StatelessWidget {
  final Project p;
  const ProjectPreview(this.p, {super.key});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: p.rw / p.rh,
      child: FittedBox(
        fit: BoxFit.fitHeight,
        alignment: Alignment.centerLeft,
        clipBehavior: Clip.hardEdge,
        child: StripView(p, thumb: true),
      ),
    );
  }
}
