import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'art.dart';
import 'models.dart';
import 'sheets.dart';
import 'store.dart';
import 'strip.dart';
import 'theme.dart';

const _maxPages = 10;

enum _Mode { none, move, handle, pan }

class EditorPage extends StatefulWidget {
  final Project project;
  const EditorPage(this.project, {super.key});
  @override
  State<EditorPage> createState() => _EditorState();
}

class _EditorState extends State<EditorPage> with SingleTickerProviderStateMixin {
  late Project p = widget.project;
  String? sel;
  double scroll = 0;
  final _undo = <String>[], _redo = <String>[];
  final _repaintKey = GlobalKey();
  late final AnimationController _fling = AnimationController.unbounded(vsync: this)..addListener(_onFling);
  bool _busy = false;

  // Canvas layout, refreshed on every build of the canvas area.
  double s = 1, leftPad = 0, top = 0, viewW = 0, viewH = 0;

  // Gesture state.
  _Mode _mode = _Mode.none;
  Layer? _active;
  double _baseScale = 1, _baseRot = 0, _travel = 0;
  Offset _startVec = Offset.zero;
  String? _snapshot;
  bool _changed = false;
  DateTime _lastTap = DateTime(0);
  String? _lastTapId;

  Layer? get _sel {
    for (final l in p.layers) {
      if (l.id == sel) return l;
    }
    return null;
  }

  double get _rightPad => max(leftPad, 96);
  double get _maxScroll => max(0, leftPad + p.stripW * s + _rightPad - viewW);

  @override
  void dispose() {
    _fling.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------ history ----

  void _push() {
    _undo.add(jsonEncode(p.toJson()));
    if (_undo.length > 60) _undo.removeAt(0);
    _redo.clear();
  }

  void _save() => Store.I.save(p);

  /// Records an undo step, applies [change], then persists.
  void _edit(VoidCallback change) {
    _push();
    setState(change);
    _save();
  }

  void _restore(List<String> from, List<String> to) {
    if (from.isEmpty) return;
    to.add(jsonEncode(p.toJson()));
    setState(() => p = Project.fromJson(jsonDecode(from.removeLast())));
    _save();
  }

  // ----------------------------------------------------------- geometry ----

  Offset _toView(Offset m) => Offset(leftPad - scroll + m.dx * s, top + m.dy * s);
  Offset _toModel(Offset v) => Offset((v.dx - leftPad + scroll) / s, (v.dy - top) / s);
  Offset _rot(Offset v, double a) => Offset(v.dx * cos(a) - v.dy * sin(a), v.dx * sin(a) + v.dy * cos(a));

  List<Offset> _corners(Layer l) {
    final z = layerSize(l) * l.scale / 2;
    final c = Offset(l.x, l.y);
    return [
      for (final v in [Offset(-z.width, -z.height), Offset(z.width, -z.height), Offset(z.width, z.height), Offset(-z.width, z.height)])
        _toView(c + _rot(v, l.rotation)),
    ];
  }

  Layer? _hit(Offset view) {
    final m = _toModel(view);
    final minHalf = 22 / s;
    for (final l in p.layers.reversed) {
      final d = _rot(m - Offset(l.x, l.y), -l.rotation);
      final z = layerSize(l) * l.scale / 2;
      if (d.dx.abs() <= max(z.width, minHalf) && d.dy.abs() <= max(z.height, minHalf)) return l;
    }
    return null;
  }

  /// Centre of the part of the strip currently on screen.
  Offset get _viewCentre => Offset(((scroll + viewW / 2 - leftPad) / s).clamp(200, p.stripW - 200), p.pageH / 2);

  // ----------------------------------------------------------- gestures ----

  void _onFling() {
    final v = _fling.value;
    if (v < 0 || v > _maxScroll) _fling.stop();
    setState(() => scroll = v.clamp(0, _maxScroll));
  }

  void _onStart(ScaleStartDetails d) {
    _fling.stop();
    final pt = d.localFocalPoint;
    _travel = 0;
    _changed = false;
    _snapshot = jsonEncode(p.toJson());
    final current = _sel;
    if (d.pointerCount == 1 && current != null && (pt - _corners(current)[2]).distance < 30) {
      _mode = _Mode.handle;
      _active = current;
      _startVec = pt - _toView(Offset(current.x, current.y));
    } else if (d.pointerCount >= 2 && current != null) {
      _mode = _Mode.move;
      _active = current;
    } else {
      final hit = _hit(pt);
      _active = hit;
      _mode = hit == null ? _Mode.pan : _Mode.move;
      if (hit != null && hit.id != sel) {
        HapticFeedback.selectionClick();
        setState(() => sel = hit.id);
      }
    }
    _baseScale = _active?.scale ?? 1;
    _baseRot = _active?.rotation ?? 0;
  }

  double _snap(double a) {
    const step = pi / 2;
    final nearest = (a / step).round() * step;
    return (a - nearest).abs() < .05 ? nearest : a;
  }

  void _onUpdate(ScaleUpdateDetails d) {
    _travel += d.focalPointDelta.distance;
    if (_mode == _Mode.pan) {
      setState(() => scroll = (scroll - d.focalPointDelta.dx).clamp(0, _maxScroll));
      return;
    }
    final a = _active;
    if (a == null || _travel < 3 && d.pointerCount < 2) return;
    setState(() {
      if (_mode == _Mode.handle) {
        final v = d.localFocalPoint - _toView(Offset(a.x, a.y));
        a.scale = (_baseScale * v.distance / max(1, _startVec.distance)).clamp(.1, 12);
        a.rotation = _snap(_baseRot + v.direction - _startVec.direction);
      } else {
        a.x = (a.x + d.focalPointDelta.dx / s).clamp(0, p.stripW);
        a.y = (a.y + d.focalPointDelta.dy / s).clamp(0, p.pageH);
        if (d.pointerCount >= 2) {
          a.scale = (_baseScale * d.scale).clamp(.1, 12);
          a.rotation = _snap(_baseRot + d.rotation);
        }
      }
      _changed = true;
    });
  }

  void _onEnd(ScaleEndDetails d) {
    final wasTap = _travel < 6;
    if (_mode == _Mode.pan) {
      if (wasTap) {
        if (sel != null) setState(() => sel = null);
      } else {
        _fling.animateWith(FrictionSimulation(.02, scroll, -d.velocity.pixelsPerSecond.dx));
      }
    } else if (_changed && _snapshot != null) {
      _undo.add(_snapshot!);
      _redo.clear();
      _save();
    } else if (wasTap && _mode == _Mode.move && _active != null) {
      final now = DateTime.now();
      final a = _active!;
      if (a.type == LayerType.text && _lastTapId == a.id && now.difference(_lastTap).inMilliseconds < 400) {
        _editTextOf(a);
      }
      _lastTap = now;
      _lastTapId = a.id;
    }
    _mode = _Mode.none;
    _active = null;
  }

  // ------------------------------------------------------------ actions ----

  void _addLayer(Layer l) => _edit(() {
        p.layers.add(l);
        sel = l.id;
      });

  Future<void> _addPhotos() async {
    final List<XFile> files;
    try {
      files = await ImagePicker().pickMultiImage(imageQuality: 92, maxWidth: 2400);
    } catch (e) {
      _toast('Could not open your photos: $e');
      return;
    }
    if (files.isEmpty || !mounted) return;
    setState(() => _busy = true);
    final centre = _viewCentre;
    final added = <Layer>[];
    for (var i = 0; i < files.length; i++) {
      try {
        final path = await Store.I.importPhoto(files[i].path);
        final buffer = await ui.ImmutableBuffer.fromFilePath(path);
        final codec = await ui.instantiateImageCodecFromBuffer(buffer, targetWidth: 64);
        final frame = await codec.getNextFrame();
        final ratio = (frame.image.width / frame.image.height).clamp(.55, 1.9);
        frame.image.dispose();
        codec.dispose();
        const w = 520.0;
        added.add(Layer(
          type: LayerType.photo,
          path: path,
          w: w,
          h: w / ratio + w * .15,
          x: (centre.dx - 120 + i * 460).clamp(200, p.stripW - 200),
          y: centre.dy + (i.isEven ? -70 : 70),
          rotation: i.isEven ? -.05 : .06,
        ));
      } catch (e) {
        _toast('One photo could not be added: $e');
      }
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (added.isEmpty) return;
    _edit(() {
      p.layers.addAll(added);
      sel = added.last.id;
    });
  }

  Future<void> _addText() async {
    final text = await editText(context, '', title: 'Add text');
    if (text == null || text.isEmpty) return;
    final c = _viewCentre;
    final dark = paperOf(p.paper).base.computeLuminance() < .3;
    _addLayer(Layer(type: LayerType.text, text: text, x: c.dx, y: c.dy, w: 900, color: dark ? 0xFFF3F1EC : 0xFF1B1C1E));
  }

  Future<void> _editTextOf(Layer l) async {
    final text = await editText(context, l.text);
    if (text == null || text.isEmpty) return;
    _edit(() => l.text = text);
  }

  Future<void> _addDef(Future<StickerDef?> pick) async {
    final d = await pick;
    if (d == null) return;
    final c = _viewCentre;
    _addLayer(Layer(type: LayerType.sticker, kind: d.kind, w: d.w, h: d.h, color: d.color, x: c.dx, y: c.dy));
  }

  Future<void> _changePaper() async {
    final id = await pickPaper(context, p.paper);
    if (id != null && id != p.paper) _edit(() => p.paper = id);
  }

  void _addPage() {
    if (p.pages >= _maxPages) {
      _toast('A scrapbook can have up to $_maxPages pages.');
      return;
    }
    _edit(() => p.pages++);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fling.value = scroll;
      _fling.animateTo(_maxScroll, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
    });
  }

  Future<void> _removeLastPage() async {
    if (p.pages <= 1) return;
    final edge = p.stripW - kPageW;
    final lost = p.layers.where((l) => l.x > edge).length;
    if (lost > 0 && !await confirm(context, 'Remove last page?', '$lost item(s) on that page will be removed too.', 'Remove')) {
      return;
    }
    _edit(() {
      p.layers.removeWhere((l) => l.x > edge);
      p.pages--;
      if (_sel == null) sel = null;
    });
  }

  Future<void> _rename() async {
    final name = await editText(context, p.name, title: 'Rename', hint: 'Scrapbook name');
    if (name != null && name.isNotEmpty) _edit(() => p.name = name);
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  // ------------------------------------------------------------- export ----

  /// Renders the strip once and cuts it into one PNG per page.
  Future<List<String>> _render() async {
    final boundary = _repaintKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    // Stay under common GPU texture limits for long scrapbooks.
    final ratio = min(1.0, 8000 / p.stripW);
    final strip = await boundary.toImage(pixelRatio: ratio);
    final pw = strip.width / p.pages;
    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final out = <String>[];
    for (var i = 0; i < p.pages; i++) {
      final rec = ui.PictureRecorder();
      final w = pw.floor(), h = strip.height;
      Canvas(rec).drawImageRect(strip, Rect.fromLTWH(i * pw, 0, pw, h.toDouble()), Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
          Paint()..filterQuality = FilterQuality.high);
      final page = await rec.endRecording().toImage(w, h);
      final bytes = await page.toByteData(format: ui.ImageByteFormat.png);
      page.dispose();
      final f = File('${dir.path}/scrapbook_${stamp}_${i + 1}.png');
      await f.writeAsBytes(bytes!.buffer.asUint8List());
      out.add(f.path);
    }
    strip.dispose();
    return out;
  }

  Future<void> _export(bool share) async {
    setState(() {
      sel = null;
      _busy = true;
    });
    try {
      await WidgetsBinding.instance.endOfFrame;
      final files = await _render();
      if (share) {
        await SharePlus.instance.share(ShareParams(files: [for (final f in files) XFile(f, mimeType: 'image/png')]));
      } else {
        if (!await Gal.hasPermission(toAlbum: true) && !await Gal.requestPermission(toAlbum: true)) {
          _toast('Allow photo access to save your scrapbook.');
          return;
        }
        for (final f in files) {
          await Gal.putImage(f, album: 'Scrapbook Studio');
        }
        _toast('Saved ${files.length} page${files.length == 1 ? '' : 's'} to your gallery.');
      }
    } catch (e) {
      _toast('Export failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _exportSheet() {
    showAppSheet<void>(
      context,
      'Export',
      Builder(
        builder: (ctx) => Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Text(
                '${p.pages} page${p.pages == 1 ? '' : 's'} are exported as separate images, in order, ready for a swipe-through post.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
            ),
            _exportTile(ctx, Icons.download_rounded, 'Save to gallery', 'Album “Scrapbook Studio”', false),
            _exportTile(ctx, Icons.ios_share_rounded, 'Share', 'Send to another app', true),
          ]),
        ),
      ),
    );
  }

  Widget _exportTile(BuildContext ctx, IconData icon, String title, String sub, bool share) => ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: CircleAvatar(backgroundColor: C.surface2, foregroundColor: C.accent, child: Icon(icon)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(sub),
        trailing: const Icon(Icons.chevron_right_rounded, color: C.muted),
        onTap: () {
          Navigator.pop(ctx);
          _export(share);
        },
      );

  // ------------------------------------------------------------- layers ----

  void _layersSheet() {
    showAppSheet<void>(
      context,
      'Layers',
      StatefulBuilder(builder: (ctx, setSheet) {
        final list = p.layers.reversed.toList();
        if (list.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Text('Nothing here yet. Add a photo, text or sticker.', style: TextStyle(color: C.muted)),
          );
        }
        return ReorderableListView.builder(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
          itemCount: list.length,
          proxyDecorator: (child, _, _) => Material(color: C.surface2, borderRadius: BorderRadius.circular(14), child: child),
          onReorderItem: (from, to) {
            _edit(() {
              final item = list.removeAt(from);
              list.insert(to, item);
              p.layers = list.reversed.toList();
            });
            setSheet(() {});
          },
          itemBuilder: (_, i) {
            final l = list[i];
            final z = layerSize(l);
            return ListTile(
              key: ValueKey(l.id),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              selected: l.id == sel,
              selectedTileColor: C.surface2,
              selectedColor: C.text,
              onTap: () {
                setState(() => sel = l.id);
                setSheet(() {});
              },
              leading: Container(
                width: 44,
                height: 44,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(10)),
                child: FittedBox(child: SizedBox(width: z.width, height: z.height, child: LayerContent(l, thumb: true))),
              ),
              title: Text(_layerName(l), maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline_rounded, color: C.muted),
                  onPressed: () {
                    _edit(() {
                      p.layers.remove(l);
                      if (sel == l.id) sel = null;
                    });
                    setSheet(() {});
                  },
                ),
                ReorderableDragStartListener(index: i, child: const Icon(Icons.drag_handle_rounded, color: C.muted)),
              ]),
            );
          },
        );
      }),
    );
  }

  String _layerName(Layer l) => switch (l.type) {
        LayerType.photo => 'Photo',
        LayerType.text => l.text,
        LayerType.sticker => l.kind.startsWith('e:') ? 'Emoji ${l.kind.substring(2)}' : 'Sticker · ${l.kind.replaceAll('_', ' ')}',
      };

  void _opacitySheet(Layer l) {
    _push();
    showAppSheet<void>(
      context,
      'Opacity',
      StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 20, 24),
          child: Row(children: [
            Expanded(
              child: Slider(
                value: l.opacity,
                min: .1,
                onChanged: (v) {
                  setState(() => l.opacity = v);
                  setSheet(() {});
                },
              ),
            ),
            SizedBox(width: 44, child: Text('${(l.opacity * 100).round()}%', textAlign: TextAlign.end)),
          ]),
        ),
      ),
      heightFactor: .3,
    ).then((_) => _save());
  }

  // ----------------------------------------------------------------- UI ----

  @override
  Widget build(BuildContext context) {
    final current = _sel;
    return Scaffold(
      body: SafeArea(
        child: Stack(children: [
          Column(children: [
            _topBar(),
            Expanded(child: _canvas()),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: current == null ? _mainBar() : _propertyBar(current),
            ),
          ]),
          if (_busy)
            const Positioned.fill(
              child: ColoredBox(color: Color(0x991B1C1E), child: Center(child: CircularProgressIndicator(color: C.accent))),
            ),
        ]),
      ),
    );
  }

  Widget _topBar() => Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
        child: Row(children: [
          IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded), tooltip: 'Back'),
          Expanded(
            child: GestureDetector(
              onTap: _rename,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
                Text('${p.rw}:${p.rh} · ${p.pages} page${p.pages == 1 ? '' : 's'}', maxLines: 1, style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
          ),
          IconButton(
            onPressed: _undo.isEmpty ? null : () => _restore(_undo, _redo),
            icon: const Icon(Icons.undo_rounded),
            tooltip: 'Undo',
          ),
          IconButton(
            onPressed: _redo.isEmpty ? null : () => _restore(_redo, _undo),
            icon: const Icon(Icons.redo_rounded),
            tooltip: 'Redo',
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz_rounded),
            tooltip: 'More',
            onSelected: (v) => switch (v) {
              'rename' => _rename(),
              'add' => _addPage(),
              _ => _removeLastPage(),
            },
            itemBuilder: (_) => [
              _menu('rename', Icons.edit_rounded, 'Rename'),
              _menu('add', Icons.add_box_outlined, 'Add page'),
              if (p.pages > 1) _menu('remove', Icons.indeterminate_check_box_outlined, 'Remove last page'),
            ],
          ),
          const SizedBox(width: 4),
          IconButton.filled(
            onPressed: _exportSheet,
            style: IconButton.styleFrom(backgroundColor: C.accent, foregroundColor: C.bg),
            icon: const Icon(Icons.ios_share_rounded, size: 20),
            tooltip: 'Export',
          ),
        ]),
      );

  PopupMenuItem<String> _menu(String v, IconData icon, String label) => PopupMenuItem(
        value: v,
        child: Row(children: [Icon(icon, size: 20), const SizedBox(width: 12), Text(label)]),
      );

  Widget _canvas() => LayoutBuilder(builder: (context, box) {
        viewW = box.maxWidth;
        viewH = box.maxHeight;
        s = min((viewH - 64) / p.pageH, (viewW - 72) / kPageW);
        leftPad = (viewW - kPageW * s) / 2;
        top = (viewH - p.pageH * s) / 2 - 8;
        scroll = scroll.clamp(0, _maxScroll);
        final current = _sel;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onScaleStart: _onStart,
          onScaleUpdate: _onUpdate,
          onScaleEnd: _onEnd,
          child: ClipRect(
            child: Stack(children: [
              Positioned(
                left: 0,
                top: 0,
                child: Transform.translate(
                  offset: Offset(leftPad - scroll, top),
                  child: Transform.scale(
                    scale: s,
                    alignment: Alignment.topLeft,
                    child: RepaintBoundary(key: _repaintKey, child: StripView(p)),
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _Overlay(
                      left: leftPad - scroll,
                      top: top,
                      pageW: kPageW * s,
                      pageH: p.pageH * s,
                      pages: p.pages,
                      corners: current == null ? null : _corners(current),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: leftPad - scroll + p.stripW * s + 20,
                top: top + p.pageH * s / 2 - 28,
                child: Material(
                  color: C.surface2,
                  shape: const CircleBorder(side: BorderSide(color: C.line)),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: _addPage,
                    child: const SizedBox(
                      width: 56,
                      height: 56,
                      child: Tooltip(message: 'Add page', child: Icon(Icons.add_rounded, size: 28)),
                    ),
                  ),
                ),
              ),
              if (p.layers.isEmpty)
                Positioned(
                  left: 0,
                  right: 0,
                  top: top + p.pageH * s / 2 - 34,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: scroll < 10 ? 1 : 0,
                      child: Column(children: [
                        Icon(Icons.add_photo_alternate_outlined,
                            size: 36, color: paperOf(p.paper).base.computeLuminance() < .3 ? Colors.white54 : Colors.black38),
                        const SizedBox(height: 8),
                        Text('Add photos to begin',
                            style: TextStyle(
                                color: paperOf(p.paper).base.computeLuminance() < .3 ? Colors.white54 : Colors.black45,
                                fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        );
      });

  Widget _bar(Key key, List<Widget> children) => Container(
        key: key,
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        height: 72,
        decoration: BoxDecoration(
          color: C.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: C.line.withValues(alpha: .6)),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          children: children,
        ),
      );

  Widget _tool(IconData icon, String label, VoidCallback onTap, {Color? color, bool active = false}) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 62),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 24, color: color ?? (active ? C.gold : C.text)),
              const SizedBox(height: 5),
              Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: color ?? C.muted)),
            ]),
          ),
        ),
      );

  Widget _mainBar() => _bar(const ValueKey('main'), [
        _tool(Icons.add_photo_alternate_rounded, 'Photos', _addPhotos),
        _tool(Icons.title_rounded, 'Text', _addText),
        _tool(Icons.auto_awesome_rounded, 'Stickers', () => _addDef(pickSticker(context))),
        _tool(Icons.category_rounded, 'Shapes', () => _addDef(pickShape(context))),
        _tool(Icons.texture_rounded, 'Paper', _changePaper),
        _tool(Icons.layers_rounded, 'Layers', _layersSheet),
        _tool(Icons.add_box_outlined, 'Page', _addPage),
      ]);

  Widget _propertyBar(Layer l) {
    final painted = l.type == LayerType.sticker && !l.kind.startsWith('e:');
    return _bar(ValueKey('props-${l.type.name}'), [
      _tool(Icons.check_rounded, 'Done', () => setState(() => sel = null), color: C.accent),
      const VerticalDivider(width: 12, indent: 18, endIndent: 18, color: C.line),
      if (l.type == LayerType.photo)
        _tool(Icons.filter_frames_rounded, 'Frame', () async {
          final f = await pickFrame(context, l.frame);
          if (f != null) _edit(() => l.frame = f);
        }),
      if (l.type == LayerType.text) ...[
        _tool(Icons.edit_rounded, 'Edit', () => _editTextOf(l)),
        _tool(Icons.font_download_rounded, 'Font', () async {
          final f = await pickFont(context, l.font);
          if (f != null) _edit(() => l.font = f);
        }),
        _tool(Icons.format_bold_rounded, 'Bold', () => _edit(() => l.bold = !l.bold), active: l.bold),
        _tool(
          const [Icons.format_align_left_rounded, Icons.format_align_center_rounded, Icons.format_align_right_rounded][l.align],
          'Align',
          () => _edit(() => l.align = (l.align + 1) % 3),
        ),
      ],
      if (l.type == LayerType.text || painted)
        _tool(Icons.palette_rounded, 'Colour', () async {
          final c = await pickColor(context, l.color);
          if (c != null) _edit(() => l.color = c);
        }),
      _tool(Icons.opacity_rounded, 'Opacity', () => _opacitySheet(l)),
      _tool(Icons.copy_rounded, 'Duplicate', () {
        final c = l.copy()
          ..x = (l.x + 60).clamp(0, p.stripW)
          ..y = (l.y + 60).clamp(0, p.pageH);
        _addLayer(c);
      }),
      _tool(Icons.flip_to_front_rounded, 'Front', () => _edit(() {
            p.layers
              ..remove(l)
              ..add(l);
          })),
      _tool(Icons.flip_to_back_rounded, 'Back', () => _edit(() {
            p.layers
              ..remove(l)
              ..insert(0, l);
          })),
      _tool(Icons.delete_outline_rounded, 'Delete', () {
        HapticFeedback.lightImpact();
        _edit(() {
          p.layers.remove(l);
          sel = null;
        });
      }, color: C.danger),
    ]);
  }
}

/// Editor-only decoration: page guides, page numbers and the selection box.
/// It sits outside the export boundary, so none of it reaches the saved image.
class _Overlay extends CustomPainter {
  final double left, top, pageW, pageH;
  final int pages;
  final List<Offset>? corners;
  _Overlay({required this.left, required this.top, required this.pageW, required this.pageH, required this.pages, this.corners});

  @override
  void paint(Canvas c, Size size) {
    final light = Paint()
      ..color = const Color(0x8CFFFFFF)
      ..strokeWidth = 1;
    final dark = Paint()
      ..color = const Color(0x8C000000)
      ..strokeWidth = 1;
    for (var i = 1; i < pages; i++) {
      final x = left + i * pageW;
      var n = 0;
      for (var y = top; y < top + pageH; y += 6, n++) {
        c.drawLine(Offset(x, y), Offset(x, min(y + 6, top + pageH)), n.isEven ? light : dark);
      }
    }
    for (var i = 0; i < pages; i++) {
      final tp = TextPainter(
        text: TextSpan(text: '${i + 1}', style: const TextStyle(color: C.muted, fontSize: 12, fontWeight: FontWeight.w600)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(c, Offset(left + i * pageW + pageW / 2 - tp.width / 2, top + pageH + 10));
    }
    final k = corners;
    if (k == null) return;
    final box = Path()..addPolygon(k, true);
    c.drawPath(
        box,
        Paint()
          ..color = const Color(0x66000000)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5);
    c.drawPath(
        box,
        Paint()
          ..color = C.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
    for (final pt in k.take(2).followedBy([k[3]])) {
      c.drawCircle(pt, 4.5, Paint()..color = C.accent);
    }
    final handle = k[2];
    c.drawCircle(handle, 14, Paint()..color = const Color(0x55000000));
    c.drawCircle(handle, 12.5, Paint()..color = C.accent);
    const icon = Icons.open_in_full_rounded;
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(fontFamily: icon.fontFamily, package: icon.fontPackage, fontSize: 14, color: C.bg),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    c.save();
    c.translate(handle.dx, handle.dy);
    c.rotate(pi / 2);
    tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
    c.restore();
  }

  @override
  bool shouldRepaint(_Overlay o) => true;
}
