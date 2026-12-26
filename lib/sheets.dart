import 'package:flutter/material.dart';
import 'art.dart';
import 'theme.dart';

Future<T?> showAppSheet<T>(BuildContext context, String title, Widget child, {double heightFactor = .6}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * heightFactor),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 10),
          Container(width: 40, height: 4, decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(2))),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 10, 6),
            child: Row(children: [
              Expanded(child: Text(title, style: Theme.of(ctx).textTheme.titleLarge)),
              IconButton(
                onPressed: () => Navigator.pop(ctx),
                style: IconButton.styleFrom(backgroundColor: C.surface2),
                icon: const Icon(Icons.close_rounded, size: 20),
                tooltip: 'Close',
              ),
            ]),
          ),
          Flexible(child: child),
        ]),
      ),
    ),
  );
}

class _Tile extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  final bool selected;
  const _Tile({required this.child, required this.onTap, this.selected = false});
  @override
  Widget build(BuildContext context) => Material(
        color: C.surface2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? C.accent : Colors.transparent, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: child),
      );
}

Widget _defPreview(StickerDef d) => Padding(
      padding: const EdgeInsets.all(12),
      child: Center(
        child: AspectRatio(aspectRatio: d.w / d.h, child: CustomPaint(painter: KindPainter(d.kind, Color(d.color)))),
      ),
    );

/// Returns a [StickerDef]; emoji come back as kind `e:<emoji>`.
Future<StickerDef?> pickSticker(BuildContext context) {
  return showAppSheet<StickerDef>(
    context,
    'Stickers',
    Builder(builder: (ctx) {
      final t = Theme.of(ctx).textTheme;
      return ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), children: [
        for (final g in stickerGroups.entries) ...[
          Padding(padding: const EdgeInsets.only(top: 10, bottom: 10), child: Text(g.key, style: t.titleMedium)),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            children: [for (final d in g.value) _Tile(onTap: () => Navigator.pop(ctx, d), child: _defPreview(d))],
          ),
        ],
        Padding(padding: const EdgeInsets.only(top: 18, bottom: 10), child: Text('Emoji', style: t.titleMedium)),
        GridView.count(
          crossAxisCount: 6,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: [
            for (final e in emojiStickers)
              _Tile(
                onTap: () => Navigator.pop(ctx, StickerDef('e:$e', 220, 220, 0xFFFFFFFF)),
                child: Center(child: Text(e, style: const TextStyle(fontSize: 26))),
              ),
          ],
        ),
      ]);
    }),
    heightFactor: .72,
  );
}

Future<StickerDef?> pickShape(BuildContext context) {
  return showAppSheet<StickerDef>(
    context,
    'Shapes',
    Builder(
      builder: (ctx) => GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        children: [for (final d in shapeDefs) _Tile(onTap: () => Navigator.pop(ctx, d), child: _defPreview(d))],
      ),
    ),
  );
}

class PaperSwatch extends StatelessWidget {
  final String id;
  final double radius;
  const PaperSwatch(this.id, {super.key, this.radius = 12});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: CustomPaint(painter: PaperPainter(id, unit: 9), child: const SizedBox.expand()),
      );
}

Future<String?> pickPaper(BuildContext context, String current) {
  return showAppSheet<String>(
    context,
    'Paper',
    Builder(
      builder: (ctx) => GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: .72,
        children: [
          for (final p in papers)
            GestureDetector(
              onTap: () => Navigator.pop(ctx, p.id),
              child: Column(children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.id == current ? C.accent : C.line, width: p.id == current ? 2 : 1),
                    ),
                    padding: const EdgeInsets.all(2),
                    child: PaperSwatch(p.id, radius: 10),
                  ),
                ),
                const SizedBox(height: 6),
                Text(p.name, style: Theme.of(ctx).textTheme.labelSmall, maxLines: 1),
              ]),
            ),
        ],
      ),
    ),
  );
}

const palette = <int>[
  0xFF1B1C1E, 0xFF3B3C41, 0xFF8E9096, 0xFFD9D4C9, 0xFFF4EDE0, 0xFFFFFFFF,
  0xFF3A2F25, 0xFF8A6F55, 0xFFC9A97C, 0xFFD1B27A, 0xFFF2DFA6, 0xFFE9B44C,
  0xFF9C2F3A, 0xFFC9584C, 0xFFD98C7A, 0xFFE2A4A0, 0xFFF3D9D4, 0xFFB7A3D0,
  0xFF34432F, 0xFF55704A, 0xFF6F8560, 0xFFA9BFA0, 0xFF8FA9BE, 0xFF35506B,
];

Future<int?> pickColor(BuildContext context, int current) {
  return showAppSheet<int>(
    context,
    'Colour',
    Builder(
      builder: (ctx) => GridView.count(
        crossAxisCount: 6,
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        children: [
          for (final v in palette)
            GestureDetector(
              onTap: () => Navigator.pop(ctx, v),
              child: Container(
                decoration: BoxDecoration(
                  color: Color(v),
                  shape: BoxShape.circle,
                  border: Border.all(color: v == current ? C.accent : C.line, width: v == current ? 3 : 1),
                ),
                child: v == current
                    ? Icon(Icons.check_rounded, size: 18, color: Color(v).computeLuminance() > .5 ? C.bg : C.text)
                    : null,
              ),
            ),
        ],
      ),
    ),
  );
}

class Choice {
  final String id, label;
  final IconData icon;
  const Choice(this.id, this.label, this.icon);
}

const frameChoices = [
  Choice('polaroid', 'Polaroid', Icons.photo_rounded),
  Choice('tape', 'Taped', Icons.push_pin_rounded),
  Choice('border', 'Border', Icons.crop_din_rounded),
  Choice('rounded', 'Rounded', Icons.rounded_corner_rounded),
  Choice('circle', 'Circle', Icons.circle_outlined),
  Choice('none', 'None', Icons.image_rounded),
];

Future<String?> pickFrame(BuildContext context, String current) {
  return showAppSheet<String>(
    context,
    'Photo frame',
    Builder(
      builder: (ctx) => GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.3,
        children: [
          for (final f in frameChoices)
            _Tile(
              selected: f.id == current,
              onTap: () => Navigator.pop(ctx, f.id),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(f.icon, size: 26),
                const SizedBox(height: 8),
                Text(f.label, style: Theme.of(ctx).textTheme.bodySmall!.copyWith(color: C.text)),
              ]),
            ),
        ],
      ),
    ),
  );
}

const fontChoices = <String, String>{
  'serif': 'Serif',
  'sans-serif': 'Sans',
  'cursive': 'Script',
  'casual': 'Handwritten',
  'monospace': 'Typewriter',
  'sans-serif-condensed': 'Condensed',
};

Future<String?> pickFont(BuildContext context, String current) {
  return showAppSheet<String>(
    context,
    'Font',
    Builder(
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
        children: [
          for (final f in fontChoices.entries)
            ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              onTap: () => Navigator.pop(ctx, f.key),
              title: Text('Our little moments', style: TextStyle(fontFamily: f.key, fontSize: 20)),
              subtitle: Text(f.value),
              trailing: f.key == current ? const Icon(Icons.check_circle_rounded, color: C.accent) : null,
            ),
        ],
      ),
    ),
  );
}

Future<String?> editText(BuildContext context, String initial, {String title = 'Text', String hint = 'Write something'}) {
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        minLines: 1,
        maxLines: 5,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: hint),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
          onPressed: () => Navigator.pop(ctx, controller.text.trim()),
          child: const Text('Done'),
        ),
      ],
    ),
  );
}

Future<bool> confirm(BuildContext context, String title, String body, String action) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body, style: const TextStyle(color: C.muted)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(action, style: const TextStyle(color: C.danger, fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
  return ok ?? false;
}
