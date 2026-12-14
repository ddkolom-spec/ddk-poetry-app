import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = 'https://dakshindinajpurerkobita.in/api';
  static const String siteUrl = 'https://dakshindinajpurerkobita.in';
  static const String logoAsset = 'assets/LOGO.png';

  static String? _token;
  static String? _deviceId;
  static Map<String, dynamic>? currentMember;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('ddk_auth_token');
    _deviceId = prefs.getString('ddk_device_id');
    if (_deviceId == null || _deviceId!.isEmpty) {
      final rnd = Random.secure();
      final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
      _deviceId = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      await prefs.setString('ddk_device_id', _deviceId!);
    }
    final memberStr = prefs.getString('ddk_member_json');
    if (memberStr != null && memberStr.isNotEmpty) {
      try {
        currentMember = jsonDecode(memberStr) as Map<String, dynamic>;
      } catch (_) {}
    }
  }

  static bool get isLoggedIn => _token != null && _token!.isNotEmpty;

  static Future<void> saveSession(String token, Map<String, dynamic> member) async {
    final prefs = await SharedPreferences.getInstance();
    _token = token;
    currentMember = member;
    await prefs.setString('ddk_auth_token', token);
    await prefs.setString('ddk_member_json', jsonEncode(member));
  }

  static Future<void> updateCachedMember(Map<String, dynamic> member) async {
    final prefs = await SharedPreferences.getInstance();
    currentMember = member;
    await prefs.setString('ddk_member_json', jsonEncode(member));
  }

  static Future<void> clearSession() async {
    try {
      await postJson('/auth.php', {'action': 'logout'});
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    _token = null;
    currentMember = null;
    await prefs.remove('ddk_auth_token');
    await prefs.remove('ddk_member_json');
  }

  static Map<String, String> _headers({bool json = true}) {
    final h = <String, String>{
      'Accept': 'application/json',
      if (_deviceId != null) 'X-Device-Id': _deviceId!,
      if (_token != null && _token!.isNotEmpty) 'Authorization': 'Bearer $_token',
    };
    if (json) {
      h['Content-Type'] = 'application/json; charset=utf-8';
    }
    return h;
  }

  static Future<Map<String, dynamic>> get(String endpoint, [Map<String, String>? query]) async {
    var uri = Uri.parse('$baseUrl$endpoint');
    if (query != null && query.isNotEmpty) {
      uri = uri.replace(queryParameters: query);
    }
    final res = await http.get(uri, headers: _headers(json: false)).timeout(const Duration(seconds: 20));
    return _decode(res);
  }

  static Future<Map<String, dynamic>> postJson(String endpoint, Map<String, dynamic> body) async {
    final uri = Uri.parse('$baseUrl$endpoint');
    final res = await http
        .post(uri, headers: _headers(json: true), body: jsonEncode(body))
        .timeout(const Duration(seconds: 25));
    return _decode(res);
  }

  static Future<Map<String, dynamic>> postMultipart(
    String endpoint,
    Map<String, String> fields, {
    File? file,
    String fileField = 'file',
  }) async {
    final uri = Uri.parse('$baseUrl$endpoint');
    final req = http.MultipartRequest('POST', uri);
    req.headers.addAll(_headers(json: false));
    req.fields.addAll(fields);
    if (file != null) {
      req.files.add(await http.MultipartFile.fromPath(fileField, file.path));
    }
    final streamed = await req.send().timeout(const Duration(seconds: 60));
    final res = await http.Response.fromStream(streamed);
    return _decode(res);
  }

  static Map<String, dynamic> _decode(http.Response res) {
    try {
      final map = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      if (res.statusCode == 401 && map['code'] == 'UNAUTHENTICATED') {
        clearSession();
      }
      return map;
    } catch (e) {
      return {'ok': false, 'message': 'সার্ভারের সাথে সংযোগে সমস্যা হয়েছে (${res.statusCode})'};
    }
  }

  static Future<void> trackStat(String type, int id, String action) async {
    try {
      await postJson('/stats.php', {'type': type, 'id': id, 'action': action});
    } catch (_) {}
  }
}
