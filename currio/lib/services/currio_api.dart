// Talks to the Currio backend (see currio-backend/README.md).
//
// By default the app uses the hosted backend on Cloudflare Workers,
// so a release APK works from any phone anywhere:
//   https://currio.currio.workers.dev
//
// To run against a backend on your own computer instead, pass the URL
// at build/run time — no code change needed:
//   flutter run --dart-define=CURRIO_API_URL=http://10.0.2.2:3000
//     (Android emulator; 10.0.2.2 is the emulator's address for your
//     computer's localhost)
//   flutter run --dart-define=CURRIO_API_URL=http://localhost:3000
//     (web / Windows / macOS / Linux)
//   flutter run --dart-define=CURRIO_API_URL=http://192.168.1.5:3000
//     (a real phone on the same Wi-Fi; use your computer's LAN IP —
//     'localhost' means the phone itself, so it will NOT work there)
//
// Every call has a generous timeout and throws on a non-200 response.
// AppState catches those errors and keeps working on its built-in
// sample data meanwhile, so the app never freezes or crashes when the
// backend is unreachable.

import 'dart:convert';

import 'package:http/http.dart' as http;

class CurrioApi {
  const CurrioApi({String baseUrl = _defaultBaseUrl}) : _base = baseUrl;

  /// Hosted backend (Cloudflare Workers). Override with
  /// --dart-define=CURRIO_API_URL=... for local development.
  static const String _defaultBaseUrl = String.fromEnvironment(
    'CURRIO_API_URL',
    defaultValue: 'https://currio.currio.workers.dev',
  );

  static const String baseUrl = _defaultBaseUrl;

  /// Generous, so a slow network does not cut calls off.
  static const Duration _timeout = Duration(seconds: 60);

  final String _base;

  Uri _u(String path, [Map<String, String>? query]) =>
      Uri.parse('$_base$path').replace(queryParameters: query);

  Future<dynamic> _get(String path, [Map<String, String>? query]) async {
    final res = await http.get(_u(path, query)).timeout(_timeout);
    if (res.statusCode != 200) throw Exception('GET $path failed: ${res.statusCode}');
    return jsonDecode(res.body);
  }

  Future<dynamic> _send(String method, String path, Map<String, dynamic> body) async {
    final headers = {'Content-Type': 'application/json'};
    final encoded = jsonEncode(body);
    final http.Response res;
    switch (method) {
      case 'POST':
        res = await http.post(_u(path), headers: headers, body: encoded).timeout(_timeout);
      case 'PUT':
        res = await http.put(_u(path), headers: headers, body: encoded).timeout(_timeout);
      case 'PATCH':
        res = await http.patch(_u(path), headers: headers, body: encoded).timeout(_timeout);
      case 'DELETE':
        res = await http.delete(_u(path), headers: headers, body: encoded).timeout(_timeout);
      default:
        throw Exception('Unsupported method $method');
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('$method $path failed: ${res.statusCode} ${res.body}');
    }
    return jsonDecode(res.body);
  }

  /// 'live' when the backend fetched fresh rates, 'fallback' when it is
  /// using its built-in sample rates (offline).
  Future<String> fetchSource() async {
    final health = await _get('/api/health') as Map<String, dynamic>;
    return (health['source'] as String?) ?? 'fallback';
  }

  Future<List<Map<String, dynamic>>> fetchCurrencies() async {
    final list = await _get('/api/currencies') as List;
    return list.cast<Map<String, dynamic>>();
  }

  Future<double> fetchRate(String from, String to) async {
    final data = await _get('/api/rate', {'from': from, 'to': to}) as Map<String, dynamic>;
    return (data['rate'] as num).toDouble();
  }

  /// Converts AND saves to history on the server when saveConversions is on.
  Future<Map<String, dynamic>> convert(String from, String to, double amount) async {
    final data = await _get('/api/convert', {'from': from, 'to': to, 'amount': amount.toString()}) as Map<String, dynamic>;
    return data;
  }

  Future<Map<String, dynamic>> fetchTrend(String from, String to, String range) async {
    final data = await _get('/api/trend', {'from': from, 'to': to, 'range': range}) as Map<String, dynamic>;
    return data;
  }

  Future<List<Map<String, dynamic>>> fetchHistory({String filter = 'all'}) async {
    final list = await _get('/api/history', {'filter': filter}) as List;
    return list.cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> addHistory(String from, String to, double amount) async {
    final data = await _send('POST', '/api/history', {'from': from, 'to': to, 'amount': amount}) as Map<String, dynamic>;
    return data;
  }

  Future<void> toggleSaved(int id, bool saved) async {
    await _send('PATCH', '/api/history/$id', {'saved': saved});
  }

  Future<void> clearHistory() async {
    await _send('DELETE', '/api/history', {});
  }

  Future<void> restoreHistory(List<Map<String, dynamic>> items) async {
    await _send('POST', '/api/history/restore', {'items': items});
  }

  Future<List<Map<String, dynamic>>> fetchFavorites() async {
    final list = await _get('/api/favorites') as List;
    return list.cast<Map<String, dynamic>>();
  }

  Future<void> addFavorite(String from, String to) async {
    await _send('POST', '/api/favorites', {'from': from, 'to': to});
  }

  Future<void> removeFavorite(String from, String to) async {
    final res = await http.delete(_u('/api/favorites/$from-$to')).timeout(_timeout);
    if (res.statusCode != 200) throw Exception('DELETE favorite failed: ${res.statusCode}');
  }

  Future<Map<String, dynamic>> fetchSettings() async {
    final data = await _get('/api/settings') as Map<String, dynamic>;
    return data;
  }

  Future<void> updateSettings(Map<String, dynamic> patch) async {
    await _send('PUT', '/api/settings', patch);
  }

  Future<Map<String, dynamic>> fetchAlerts() async {
    final data = await _get('/api/alerts') as Map<String, dynamic>;
    return data;
  }

  Future<Map<String, dynamic>> fetchAlert(String from, String to) async {
    final data = await _get('/api/alerts/$from-$to') as Map<String, dynamic>;
    return data;
  }

  Future<void> saveAlert(String from, String to, double target, bool enabled) async {
    await _send('PUT', '/api/alerts/$from-$to', {'target': target, 'enabled': enabled});
  }

  Future<List<String>> fetchRecents() async {
    final list = await _get('/api/recent') as List;
    return list.map((e) => e.toString()).toList();
  }

  Future<void> addRecent(String code) async {
    await _send('POST', '/api/recent', {'code': code});
  }
}
