import 'dart:convert';
import 'dart:io';

import '../core/save_data.dart';

abstract class SaveRepository {
  Future<SaveData> load();
  Future<void> save(SaveData data);
}

/// JSON file store with atomic writes and recovery.
///
/// * write goes to `save.json.tmp`, is flushed, then renamed over
///   `save.json` (rename is atomic on Android/iOS file systems);
/// * the previous good file is kept as `save.json.bak`;
/// * on load, a corrupt main file falls back to the backup, and a corrupt
///   backup falls back to a fresh save. Nothing throws to the UI.
class FileSaveRepository implements SaveRepository {
  FileSaveRepository(this.directory);

  final Directory directory;

  File get _main => File('${directory.path}/save.json');
  File get _tmp => File('${directory.path}/save.json.tmp');
  File get _bak => File('${directory.path}/save.json.bak');

  /// Set when the last load had to recover from a damaged file.
  bool recoveredFromCorruption = false;

  @override
  Future<SaveData> load() async {
    recoveredFromCorruption = false;
    final main = await _tryRead(_main);
    if (main != null) return main;
    if (await _main.exists()) recoveredFromCorruption = true;
    final bak = await _tryRead(_bak);
    if (bak != null) return bak;
    if (await _bak.exists()) recoveredFromCorruption = true;
    return SaveData();
  }

  Future<SaveData?> _tryRead(File f) async {
    try {
      if (!await f.exists()) return null;
      final text = await f.readAsString();
      final json = jsonDecode(text);
      if (json is! Map<String, dynamic>) return null;
      return SaveData.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  Future<void> _queue = Future.value();

  /// Writes are serialized so two quick saves can't interleave.
  @override
  Future<void> save(SaveData data) {
    final text = jsonEncode(data.toJson());
    _queue = _queue.then((_) => _write(text)).catchError((_) {});
    return _queue;
  }

  Future<void> _write(String text) async {
    await directory.create(recursive: true);
    final raf = await _tmp.open(mode: FileMode.write);
    await raf.writeString(text);
    await raf.flush();
    await raf.close();
    if (await _main.exists()) {
      // Keep the last good save as a backup before replacing it.
      if (await _tryRead(_main) != null) await _main.copy(_bak.path);
    }
    await _tmp.rename(_main.path);
  }
}

/// In-memory store for tests and previews.
class MemorySaveRepository implements SaveRepository {
  MemorySaveRepository([this._json]);
  Map<String, dynamic>? _json;
  int saves = 0;

  @override
  Future<SaveData> load() async =>
      _json == null ? SaveData() : SaveData.fromJson(_json!);

  @override
  Future<void> save(SaveData data) async {
    saves++;
    _json = jsonDecode(jsonEncode(data.toJson())) as Map<String, dynamic>;
  }

  Map<String, dynamic>? get raw => _json;
}
