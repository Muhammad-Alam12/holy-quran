import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/asset_paths.dart';
import 'dua_models.dart';

/// Loads the bundled dua library and stores favourites / last opened.
class DuaRepository {
  DuaRepository({required this.prefs, AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle;

  final SharedPreferences prefs;
  final AssetBundle _bundle;

  static const _favKey = 'dua_favourites';
  static const _recentKey = 'dua_recent';

  List<DuaInfo>? _index;
  String source = '';
  final Map<int, DuaText> _cache = {};

  Future<List<DuaInfo>> loadIndex() async {
    if (_index != null) return _index!;
    final raw = await _bundle.loadString(AssetPaths.duaIndex);
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final src = j['source'];
    source = src is String
        ? src
        : src is Map
        ? src.values.whereType<String>().join('\n')
        : '';
    _index = (j['items'] as List)
        .map((e) => DuaInfo.fromJson(e as Map<String, dynamic>))
        .toList();
    return _index!;
  }

  List<DuaCollection>? _collections;

  /// Curated collections; an empty list if the file is missing or broken
  /// (the full library sections never depend on it).
  Future<List<DuaCollection>> loadCollections() async {
    if (_collections != null) return _collections!;
    try {
      final j = jsonDecode(
        await _bundle.loadString(AssetPaths.duaCollections),
      ) as Map<String, dynamic>;
      return _collections = (j['collections'] as List)
          .map((e) => DuaCollection.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return _collections = const [];
    }
  }

  Future<DuaText> loadText(int id) async {
    final cached = _cache[id];
    if (cached != null) return cached;
    final raw = await _bundle.loadString(AssetPaths.duaText(id));
    final text = DuaText.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    if (_cache.length > 20) _cache.remove(_cache.keys.first);
    _cache[id] = text;
    return text;
  }

  Set<int> favourites() =>
      (prefs.getStringList(_favKey) ?? const []).map(int.parse).toSet();

  Future<void> saveFavourites(Set<int> ids) =>
      prefs.setStringList(_favKey, ids.map((e) => '$e').toList());

  List<int> recent() =>
      (prefs.getStringList(_recentKey) ?? const []).map(int.parse).toList();

  Future<void> pushRecent(int id) {
    final list = recent()..remove(id);
    list.insert(0, id);
    return prefs.setStringList(
      _recentKey,
      list.take(30).map((e) => '$e').toList(),
    );
  }
}
