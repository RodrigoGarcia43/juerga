import 'dart:convert';

import 'package:flutter/services.dart';

import 'app_state.dart';

/// Carga y cachea los JSON de contenido de assets/content/<idioma>/.
class Content {
  static final Map<String, dynamic> _cache = {};

  static Future<Map<String, dynamic>> load(String file) async {
    final lang = AppState.langStatic;
    final key = '$lang/$file';
    if (_cache.containsKey(key)) return _cache[key];
    final raw = await rootBundle.loadString('assets/content/$lang/$file.json');
    final data = Map<String, dynamic>.from(jsonDecode(raw));
    _cache[key] = data;
    return data;
  }

  static Future<List<String>> strings(String file, String field) async {
    final d = await load(file);
    return (d[field] as List).map((e) => e.toString()).toList();
  }

  static Future<List<Category>> categories(String file) async {
    final d = await load(file);
    return (d['categories'] as List)
        .map((e) => Category(
              id: e['id'],
              name: e['name'],
              icon: e['icon'] ?? '🎲',
              words: (e['words'] as List).map((w) => w.toString()).toList(),
            ))
        .toList();
  }
}

class Category {
  final String id;
  final String name;
  final String icon;
  final List<String> words;
  Category({required this.id, required this.name, required this.icon, required this.words});
}
