import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'models.dart';

/// Projects are stored as one JSON file each, photos are copied next to them
/// so a scrapbook keeps working after the original is deleted from the gallery.
class Store extends ChangeNotifier {
  static final Store I = Store();

  late Directory _projects, _photos;
  List<Project> projects = [];

  Future<void> load() async {
    final root = await getApplicationDocumentsDirectory();
    _projects = await Directory('${root.path}/projects').create(recursive: true);
    _photos = await Directory('${root.path}/photos').create(recursive: true);
    final list = <Project>[];
    await for (final f in _projects.list()) {
      if (f is! File || !f.path.endsWith('.json')) continue;
      try {
        list.add(Project.fromJson(jsonDecode(await f.readAsString())));
      } catch (e) {
        debugPrint('Skipping unreadable project ${f.path}: $e');
      }
    }
    list.sort((a, b) => b.updated.compareTo(a.updated));
    projects = list;
    notifyListeners();
  }

  File _file(String id) => File('${_projects.path}/$id.json');

  Future<void> save(Project p) async {
    p.updated = DateTime.now();
    projects.removeWhere((e) => e.id == p.id);
    projects.insert(0, p);
    notifyListeners();
    await _file(p.id).writeAsString(jsonEncode(p.toJson()));
  }

  Future<void> remove(Project p) async {
    projects.removeWhere((e) => e.id == p.id);
    notifyListeners();
    final f = _file(p.id);
    if (await f.exists()) await f.delete();
  }

  Future<Project> duplicate(Project p) async {
    final copy = Project.fromJson(p.toJson())
      ..id = newId()
      ..name = '${p.name} copy';
    await save(copy);
    return copy;
  }

  Future<String> importPhoto(String source) async {
    final dot = source.lastIndexOf('.');
    final ext = dot > source.lastIndexOf('/') ? source.substring(dot) : '.jpg';
    final dest = '${_photos.path}/${newId()}$ext';
    await File(source).copy(dest);
    return dest;
  }
}
