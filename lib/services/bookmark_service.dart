import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class BookmarkService {
  static const String _key = 'ddk_offline_bookmarks';

  static Future<List<Map<String, dynamic>>> getAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  static Future<bool> isBookmarked(int poemId) async {
    final all = await getAll();
    return all.any((p) => (p['id'] as int?) == poemId);
  }

  static Future<bool> toggle(Map<String, dynamic> poem) async {
    final prefs = await SharedPreferences.getInstance();
    final all = await getAll();
    final id = poem['id'] as int;
    final idx = all.indexWhere((p) => (p['id'] as int?) == id);
    bool saved;
    if (idx >= 0) {
      all.removeAt(idx);
      saved = false;
    } else {
      all.insert(0, {
        'id': id,
        'title': poem['title'],
        'poet_name': poem['poet']?['name'] ?? poem['poet_name'] ?? '',
        'category': poem['category'] ?? '',
        'subcategory': poem['subcategory'] ?? '',
        'poem_text': poem['poem_text'] ?? '',
        'cover_url': poem['cover_url'] ?? '',
        'saved_at': DateTime.now().toIso8601String(),
      });
      saved = true;
    }
    await prefs.setString(_key, jsonEncode(all));
    return saved;
  }
}
