import 'dart:math';

/// Every page is 1080 model pixels wide. Layer coordinates live in this space,
/// measured from the left edge of the whole strip, so a layer can sit across
/// two pages and give a seamless swipe-through result.
const double kPageW = 1080;

enum LayerType { photo, text, sticker }

final _rnd = Random();
String newId() => '${DateTime.now().microsecondsSinceEpoch}${_rnd.nextInt(9999)}';

class Layer {
  String id;
  LayerType type;
  double x, y; // centre
  double w, h; // unscaled size (for text: w is the wrap width)
  double scale, rotation, opacity;
  String path; // photo file
  String frame; // photo frame style
  String text, font;
  bool bold;
  int align; // 0 left, 1 centre, 2 right
  String kind; // sticker / shape kind
  int color;

  Layer({
    String? id,
    required this.type,
    this.x = 0,
    this.y = 0,
    this.w = 240,
    this.h = 240,
    this.scale = 1,
    this.rotation = 0,
    this.opacity = 1,
    this.path = '',
    this.frame = 'polaroid',
    this.text = '',
    this.font = 'serif',
    this.bold = false,
    this.align = 1,
    this.kind = '',
    this.color = 0xFF1B1C1E,
  }) : id = id ?? newId();

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'x': x,
        'y': y,
        'w': w,
        'h': h,
        'scale': scale,
        'rotation': rotation,
        'opacity': opacity,
        'path': path,
        'frame': frame,
        'text': text,
        'font': font,
        'bold': bold,
        'align': align,
        'kind': kind,
        'color': color,
      };

  factory Layer.fromJson(Map<String, dynamic> j) => Layer(
        id: j['id'],
        type: LayerType.values.byName(j['type']),
        x: (j['x'] as num).toDouble(),
        y: (j['y'] as num).toDouble(),
        w: (j['w'] as num).toDouble(),
        h: (j['h'] as num).toDouble(),
        scale: (j['scale'] as num).toDouble(),
        rotation: (j['rotation'] as num).toDouble(),
        opacity: (j['opacity'] as num).toDouble(),
        path: j['path'] ?? '',
        frame: j['frame'] ?? 'polaroid',
        text: j['text'] ?? '',
        font: j['font'] ?? 'serif',
        bold: j['bold'] ?? false,
        align: j['align'] ?? 1,
        kind: j['kind'] ?? '',
        color: j['color'] ?? 0xFF1B1C1E,
      );

  Layer copy() => Layer.fromJson(toJson())..id = newId();
}

class Project {
  String id, name, paper;
  int rw, rh, pages;
  List<Layer> layers;
  DateTime updated;

  Project({
    String? id,
    this.name = 'Untitled scrapbook',
    this.paper = 'cream',
    this.rw = 4,
    this.rh = 5,
    this.pages = 3,
    List<Layer>? layers,
    DateTime? updated,
  })  : id = id ?? newId(),
        layers = layers ?? [],
        updated = updated ?? DateTime.now();

  double get pageH => kPageW * rh / rw;
  double get stripW => kPageW * pages;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'paper': paper,
        'rw': rw,
        'rh': rh,
        'pages': pages,
        'updated': updated.toIso8601String(),
        'layers': layers.map((l) => l.toJson()).toList(),
      };

  factory Project.fromJson(Map<String, dynamic> j) => Project(
        id: j['id'],
        name: j['name'],
        paper: j['paper'],
        rw: j['rw'],
        rh: j['rh'],
        pages: j['pages'],
        updated: DateTime.parse(j['updated']),
        layers: (j['layers'] as List).map((e) => Layer.fromJson(e)).toList(),
      );
}

/// Ready-made decorated starting points. Photos are added by the user.
class Starter {
  final String name, paper;
  final List<Layer> Function(double pageH) build;
  const Starter(this.name, this.paper, this.build);

  Project create(int rw, int rh) {
    final p = Project(name: name, paper: paper, rw: rw, rh: rh, pages: 3);
    p.layers = build(p.pageH);
    return p;
  }
}

Layer _st(String kind, double x, double y, double w, double h, int color, [double rot = 0, double scale = 1]) =>
    Layer(type: LayerType.sticker, kind: kind, x: x, y: y, w: w, h: h, color: color, rotation: rot, scale: scale);

Layer _tx(String text, double x, double y, String font, int color, [double scale = 1, double rot = 0, bool bold = false]) =>
    Layer(type: LayerType.text, text: text, x: x, y: y, w: 900, font: font, color: color, scale: scale, rotation: rot, bold: bold);

final starters = <Starter>[
  Starter('Kraft memories', 'kraft', (h) => [
        _st('torn', 540, h * .14, 600, 160, 0xFFF4EDE0, -.03, 1.3),
        _tx('memories', 540, h * .14, 'cursive', 0xFF3A2F25, 1.5, -.03),
        _st('tape', 1080, h * .3, 420, 90, 0xFFE9D7A8, -.5),
        _st('branch', 170, h * .78, 200, 360, 0xFF6F8560, .5, 1.3),
        _st('daisy', 980, h * .82, 240, 240, 0xFFFDFBF5, 0, 1.1),
        _st('flower', 1250, h * .86, 240, 240, 0xFFD98C7A, .3, .8),
        _st('tape_stripe', 2160, h * .2, 420, 90, 0xFFC97B63, .4),
        _st('heart', 2960, h * .16, 240, 240, 0xFFC9584C, .2, .7),
        _st('sprig', 3060, h * .8, 200, 320, 0xFFB5463C, -.3, 1.2),
        _tx('the little things', 2700, h * .9, 'serif', 0xFF3A2F25, .9),
      ]),
  Starter('In bloom', 'sage', (h) => [
        _tx('in bloom', 540, h * .12, 'serif', 0xFF34432F, 1.7),
        _st('leaf', 120, h * .3, 180, 300, 0xFF6F8560, -.6, 1.2),
        _st('tulip', 960, h * .8, 200, 320, 0xFFE2A4A0, .2, 1.4),
        _st('flower', 1080, h * .5, 240, 240, 0xFFF3D9D4, 0, 1.4),
        _st('daisy', 1700, h * .14, 240, 240, 0xFFFDFBF5, 0, .9),
        _st('branch', 2160, h * .75, 200, 360, 0xFF55704A, -.4, 1.5),
        _st('tape_dot', 2700, h * .1, 420, 90, 0xFFF3D9D4, .08, 1.1),
        _st('label', 2800, h * .9, 360, 160, 0xFFFDFBF5, -.06),
      ]),
  Starter('Good nights', 'night', (h) => [
        _st('moon', 860, h * .16, 240, 240, 0xFFF2DFA6, -.3, 1.2),
        _tx('good nights', 480, h * .9, 'cursive', 0xFFF3F1EC, 1.5),
        _st('sparkle', 200, h * .15, 240, 240, 0xFFF2DFA6, 0, .6),
        _st('star', 1080, h * .6, 240, 240, 0xFFD1B27A, .3, .7),
        _st('sparkle', 1500, h * .12, 240, 240, 0xFFF3F1EC, .2, .45),
        _st('cloud', 2100, h * .14, 320, 200, 0xFF3B3C41, 0, 1.5),
        _st('star', 2900, h * .2, 240, 240, 0xFFF2DFA6, -.2, .5),
        _st('tape', 2700, h * .88, 420, 90, 0xFFD1B27A, -.1),
      ]),
];
