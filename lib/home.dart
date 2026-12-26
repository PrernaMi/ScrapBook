import 'package:flutter/material.dart';
import 'art.dart';
import 'editor.dart';
import 'models.dart';
import 'sheets.dart';
import 'store.dart';
import 'strip.dart';
import 'theme.dart';

class _Format {
  final String label;
  final int rw, rh;
  final IconData icon;
  const _Format(this.label, this.rw, this.rh, this.icon);
}

const _formats = [
  _Format('Portrait', 4, 5, Icons.crop_portrait_rounded),
  _Format('Classic', 3, 4, Icons.crop_3_2_rounded),
  _Format('Square', 1, 1, Icons.crop_square_rounded),
  _Format('Story', 9, 16, Icons.smartphone_rounded),
  _Format('Wide', 16, 9, Icons.crop_16_9_rounded),
];

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  Future<void> _open(BuildContext context, Project p) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => EditorPage(p)));

  /// Asks for a format, then creates and opens the project.
  Future<void> _create(BuildContext context, {String paper = 'cream', Starter? starter}) async {
    final choice = await showAppSheet<(_Format, int)>(context, 'New scrapbook', _NewSheet(fixedPages: starter != null));
    if (choice == null || !context.mounted) return;
    final (f, pages) = choice;
    final p = starter?.create(f.rw, f.rh) ?? Project(paper: paper, rw: f.rw, rh: f.rh, pages: pages);
    await Store.I.save(p);
    if (context.mounted) _open(context, p);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _create(context),
        backgroundColor: C.accent,
        foregroundColor: C.bg,
        elevation: 2,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New scrapbook', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Store.I,
          builder: (context, _) {
            final projects = Store.I.projects;
            return CustomScrollView(slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  child: Row(children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: C.accent, borderRadius: BorderRadius.circular(14)),
                      child: const Icon(Icons.auto_stories_rounded, color: C.bg),
                    ),
                    const SizedBox(width: 12),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Scrapbook Studio', style: t.titleLarge),
                      Text('Photo collages that scroll', style: t.bodySmall),
                    ]),
                  ]),
                ),
              ),
              SliverToBoxAdapter(child: _Hero(onTap: () => _create(context))),
              _title(t, 'Starter designs', 'Just add photos'),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 232,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: starters.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 14),
                    itemBuilder: (_, i) {
                      final st = starters[i];
                      return _Card(
                        width: 156,
                        onTap: () => _create(context, starter: st),
                        preview: ProjectPreview(st.create(4, 5)),
                        title: st.name,
                        subtitle: '3 pages',
                      );
                    },
                  ),
                ),
              ),
              _title(t, 'Papers', 'Start from a background'),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 112,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: papers.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (_, i) => GestureDetector(
                      onTap: () => _create(context, paper: papers[i].id),
                      child: Column(children: [
                        Container(
                          width: 68,
                          height: 84,
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: C.line)),
                          child: PaperSwatch(papers[i].id, radius: 13),
                        ),
                        const SizedBox(height: 8),
                        Text(papers[i].name, style: t.labelSmall),
                      ]),
                    ),
                  ),
                ),
              ),
              _title(t, 'Your scrapbooks', projects.isEmpty ? null : '${projects.length} saved'),
              if (projects.isEmpty)
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: C.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: C.line.withValues(alpha: .6)),
                    ),
                    child: Column(children: [
                      const Icon(Icons.photo_library_outlined, size: 40, color: C.muted),
                      const SizedBox(height: 12),
                      Text('No scrapbooks yet', style: t.titleMedium),
                      const SizedBox(height: 4),
                      Text('Your saved work will appear here.', style: t.bodySmall),
                    ]),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                  sliver: SliverGrid.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 14,
                      mainAxisExtent: 268,
                    ),
                    itemCount: projects.length,
                    itemBuilder: (_, i) {
                      final p = projects[i];
                      return _Card(
                        onTap: () => _open(context, p),
                        preview: ProjectPreview(p),
                        title: p.name,
                        subtitle: '${p.rw}:${p.rh} · ${p.pages} page${p.pages == 1 ? '' : 's'}',
                        menu: PopupMenuButton<String>(
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.more_vert_rounded, size: 20, color: C.muted),
                          tooltip: 'Options',
                          onSelected: (v) async {
                            if (v == 'rename') {
                              final name = await editText(context, p.name, title: 'Rename', hint: 'Scrapbook name');
                              if (name != null && name.isNotEmpty) {
                                p.name = name;
                                Store.I.save(p);
                              }
                            } else if (v == 'copy') {
                              Store.I.duplicate(p);
                            } else if (await confirm(context, 'Delete scrapbook?', '“${p.name}” will be removed for good.', 'Delete')) {
                              Store.I.remove(p);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'rename', child: Text('Rename')),
                            PopupMenuItem(value: 'copy', child: Text('Duplicate')),
                            PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: C.danger))),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ]);
          },
        ),
      ),
    );
  }

  Widget _title(TextTheme t, String title, String? sub) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: Text(title, style: t.titleLarge)),
            if (sub != null) Text(sub, style: t.bodySmall),
          ]),
        ),
      );
}

class _Hero extends StatelessWidget {
  final VoidCallback onTap;
  const _Hero({required this.onTap});

  Widget _sticker(String kind, int color, double w, double h, double angle) => Transform.rotate(
        angle: angle,
        child: SizedBox(width: w, height: h, child: CustomPaint(painter: KindPainter(kind, Color(color)))),
      );

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      height: 190,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: C.line.withValues(alpha: .7)),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.surface2, C.surface]),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        Positioned(
          right: 18,
          top: 26,
          child: Transform.rotate(
            angle: .1,
            child: Container(
              width: 104,
              height: 126,
              padding: const EdgeInsets.fromLTRB(7, 7, 7, 26),
              decoration: const BoxDecoration(
                color: Color(0xFFFDFCF8),
                boxShadow: [BoxShadow(color: Colors.black38, blurRadius: 16, offset: Offset(0, 8))],
              ),
              child: const CustomPaint(painter: PaperPainter('dusk')),
            ),
          ),
        ),
        Positioned(right: 62, top: 14, child: _sticker('tape', 0xFFE9D7A8, 74, 18, -.12)),
        Positioned(right: 104, bottom: 18, child: _sticker('branch', 0xFF6F8560, 50, 92, -.5)),
        Positioned(right: 6, bottom: 10, child: _sticker('flower', 0xFFD98C7A, 54, 54, .3)),
        Positioned(right: 138, top: 20, child: _sticker('sparkle', 0xFFD1B27A, 20, 20, 0)),
        Padding(
          padding: const EdgeInsets.all(22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 190, child: Text('Turn your photos into a scroll of memories', style: t.headlineSmall!.copyWith(fontSize: 21, height: 1.2))),
            const Spacer(),
            FilledButton.icon(
              onPressed: onTap,
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44), shape: const StadiumBorder()),
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text('Start creating', style: TextStyle(fontSize: 14)),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _Card extends StatelessWidget {
  final double? width;
  final VoidCallback onTap;
  final Widget preview;
  final String title, subtitle;
  final Widget? menu;
  const _Card({this.width, required this.onTap, required this.preview, required this.title, required this.subtitle, this.menu});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SizedBox(
      width: width,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Material(
            color: C.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: C.line.withValues(alpha: .6)),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Center(
                  child: DecoratedBox(
                    decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Colors.black38, blurRadius: 12, offset: Offset(0, 6))]),
                    child: IgnorePointer(child: preview),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleMedium!.copyWith(fontSize: 14)),
              Text(subtitle, style: t.bodySmall),
            ]),
          ),
          if (menu != null) SizedBox(width: 32, height: 32, child: menu),
        ]),
      ]),
    );
  }
}

class _NewSheet extends StatefulWidget {
  final bool fixedPages;
  const _NewSheet({required this.fixedPages});
  @override
  State<_NewSheet> createState() => _NewSheetState();
}

class _NewSheetState extends State<_NewSheet> {
  int format = 0, pages = 3;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text('Format', style: t.bodySmall),
        const SizedBox(height: 10),
        SizedBox(
          height: 132,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _formats.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final f = _formats[i];
              final on = i == format;
              return GestureDetector(
                onTap: () => setState(() => format = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 92,
                  decoration: BoxDecoration(
                    color: C.surface2,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: on ? C.accent : Colors.transparent, width: 2),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    SizedBox(
                      height: 56,
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: f.rw / f.rh,
                          child: Container(
                            decoration: BoxDecoration(
                              color: on ? C.accent : C.line,
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text('${f.rw}:${f.rh}', style: t.titleMedium!.copyWith(fontSize: 14)),
                    Text(f.label, style: t.labelSmall),
                  ]),
                ),
              );
            },
          ),
        ),
        if (!widget.fixedPages) ...[
          const SizedBox(height: 20),
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Pages', style: t.titleMedium),
                Text('Photos can stretch across pages', style: t.bodySmall),
              ]),
            ),
            IconButton.filledTonal(
              onPressed: pages > 1 ? () => setState(() => pages--) : null,
              style: IconButton.styleFrom(backgroundColor: C.surface2, foregroundColor: C.text),
              icon: const Icon(Icons.remove_rounded),
              tooltip: 'Fewer pages',
            ),
            SizedBox(width: 44, child: Text('$pages', textAlign: TextAlign.center, style: t.titleLarge)),
            IconButton.filledTonal(
              onPressed: pages < 10 ? () => setState(() => pages++) : null,
              style: IconButton.styleFrom(backgroundColor: C.surface2, foregroundColor: C.text),
              icon: const Icon(Icons.add_rounded),
              tooltip: 'More pages',
            ),
          ]),
        ],
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => Navigator.pop(context, (_formats[format], pages)),
            child: const Text('Create'),
          ),
        ),
      ]),
    );
  }
}
