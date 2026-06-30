import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

/// Cliente HTTP del backend Core Mobile.
///
/// Base URL por orden de prioridad:
///  1. --dart-define=API_BASE_URL=https://...  (producción)
///  2. http://localhost:8010                     (web/escritorio local)
///  3. http://10.0.2.2:8010                     (emulador Android)
///
/// Mantiene el token JWT en memoria y lo adjunta como Bearer en cada request.
class ApiClient {
  static String get baseUrl {
    const fromEnv = String.fromEnvironment('API_BASE_URL');
    if (fromEnv.isNotEmpty) return fromEnv;
    if (kIsWeb) return 'http://localhost:8010';
    return 'http://10.0.2.2:8010';
  }

  final http.Client _http;
  String? _token;

  ApiClient([http.Client? client]) : _http = client ?? http.Client();

  void setToken(String? token) => _token = token;
  void clearToken() => _token = null;
  bool get hasToken => _token != null;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<dynamic> get(String path) async {
    debugPrint('[ApiClient] GET $baseUrl$path');
    try {
      final res = await _http
          .get(_uri(path), headers: _headers)
          .timeout(const Duration(seconds: 15));
      debugPrint('[ApiClient] Response ${res.statusCode}');
      return _procesar(res);
    } catch (e) {
      debugPrint('[ApiClient] GET error: $e');
      rethrow;
    }
  }

  Future<dynamic> post(String path, Map<String, dynamic> body) async {
    debugPrint('[ApiClient] POST $baseUrl$path');
    try {
      final res = await _http
          .post(_uri(path), headers: _headers, body: jsonEncode(body))
          .timeout(const Duration(seconds: 15));
      debugPrint('[ApiClient] Response ${res.statusCode}');
      return _procesar(res);
    } catch (e) {
      debugPrint('[ApiClient] POST error: $e');
      rethrow;
    }
  }

  dynamic _procesar(http.Response res) {
    final ok = res.statusCode >= 200 && res.statusCode < 300;
    final cuerpo = res.body.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
    if (ok) return cuerpo;
    final detalle = (cuerpo is Map && cuerpo['detail'] != null)
        ? cuerpo['detail'].toString()
        : 'Error ${res.statusCode}';
    throw ApiException(res.statusCode, detalle);
  }
}

/// Error de API con codigo HTTP y mensaje del backend (campo `detail`).
class ApiException implements Exception {
  final int statusCode;
  final String message;
  ApiException(this.statusCode, this.message);
  @override
  String toString() => message;
}

/// Singleton de Riverpod para inyectar el cliente en repositorios.
final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());
