import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Thrown for every non-2xx API response.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiResult<T> {
  const ApiResult(this.data, {this.meta, this.message});

  final T data;
  final Map<String, dynamic>? meta;
  final String? message;
}

/// Compile-time API URL. Production builds set this with --dart-define.
const configuredApiUrl = String.fromEnvironment('EDUFLOW_API_URL');

/// A leading slash is relative to the document, which would resolve against
/// Flutter's `/mobile/` base href. Always turn it into an absolute URL.
String absoluteApiUrl(String url) =>
    url.startsWith('/') ? Uri.base.resolve(url).toString() : url;

String defaultApiUrl() {
  if (configuredApiUrl.isNotEmpty) return configuredApiUrl;
  if (kIsWeb) return 'https://eduflow-lms-gamma-two.vercel.app/api';
  switch (defaultTargetPlatform) {
    case TargetPlatform.android:
      return 'http://10.0.2.2:5000/api';
    default:
      return 'https://eduflow-lms-gamma-two.vercel.app/api';
  }
}

class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;
  final Map<String, dynamic> user;
}

/// Thin wrapper around the EduFlow REST API.
///
/// The access token is attached to every request and a 401 automatically
/// triggers one refresh-token attempt before the error is surfaced.
class ApiClient {
  ApiClient({http.Client? client}) : _http = client ?? http.Client();

  final http.Client _http;
  late SharedPreferences _prefs;

  static const _baseKey = 'eduflow.baseUrl';
  static const _accessKey = 'eduflow.accessToken';
  static const _refreshKey = 'eduflow.refreshToken';

  String baseUrl = absoluteApiUrl(defaultApiUrl());
  String? accessToken;
  String? refreshToken;

  /// Set by Session so an expired refresh ends the session everywhere instead
  /// of leaving the user on screens that keep failing silently.
  void Function()? onAuthLost;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    if (configuredApiUrl.isNotEmpty) {
      // A deployed build always talks to its compiled API. Ignore any URL a
      // previous debug build or manual test saved on this device.
      baseUrl = absoluteApiUrl(configuredApiUrl);
      await _prefs.remove(_baseKey);
    } else {
      baseUrl = _prefs.getString(_baseKey) ?? baseUrl;
    }
    accessToken = _prefs.getString(_accessKey);
    refreshToken = _prefs.getString(_refreshKey);
  }

  Future<void> setBaseUrl(String url) async {
    if (configuredApiUrl.isNotEmpty) {
      baseUrl = absoluteApiUrl(configuredApiUrl);
      return;
    }
    var normalized = url.trim();
    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    if (!normalized.endsWith('/api')) normalized = '$normalized/api';
    baseUrl = normalized;
    await _prefs.setString(_baseKey, baseUrl);
  }

  /// Turns a server-relative media path such as `/uploads/lesson-files/x.pdf`
  /// into an absolute URL the device can open. Cloudinary URLs pass through.
  String mediaUrl(String url) {
    if (!url.startsWith('/')) return url;
    final base = Uri.parse(baseUrl);
    return base.replace(path: url.split('?').first, query: null).toString();
  }

  Future<void> _persistTokens() async {
    if (accessToken != null) await _prefs.setString(_accessKey, accessToken!);
    if (refreshToken != null) {
      await _prefs.setString(_refreshKey, refreshToken!);
    }
  }

  Future<void> clearTokens() async {
    accessToken = null;
    refreshToken = null;
    await _prefs.remove(_accessKey);
    await _prefs.remove(_refreshKey);
  }

  /// Refreshes a token that is already expired before the first request, so a
  /// restored session does not make a visible 401 call on every cold start.
  Future<void> ensureFreshAccessToken() async {
    if (accessToken == null || refreshToken == null) return;
    final expiresAt = _tokenExpiry(accessToken);
    if (expiresAt == null) return;
    if (DateTime.now()
        .toUtc()
        .add(const Duration(seconds: 30))
        .isBefore(expiresAt)) {
      return;
    }
    await _refresh();
  }

  DateTime? _tokenExpiry(String? token) {
    if (token == null) return null;
    final parts = token.split('.');
    if (parts.length < 2) return null;
    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      ) as Map<String, dynamic>;
      final exp = payload['exp'];
      final seconds = exp is num
          ? exp.toInt()
          : exp is String
          ? int.tryParse(exp)
          : null;
      if (seconds == null) return null;
      return DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true);
    } on Object {
      return null;
    }
  }

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    if (accessToken != null) 'Authorization': 'Bearer $accessToken',
  };

  Future<Uri> _uri(String path, Map<String, dynamic>? query) async {
    final base = Uri.parse(baseUrl);
    final segments = [
      ...base.pathSegments,
      ...path.split('/').where((p) => p.isNotEmpty),
    ];
    final params = <String, String>{};
    query?.forEach((key, value) {
      if (value != null && value.toString().isNotEmpty) {
        params[key] = value.toString();
      }
    });
    return base.replace(
      pathSegments: segments,
      queryParameters: params.isEmpty ? null : params,
    );
  }

  Future<ApiResult<dynamic>> get(String path, [Map<String, dynamic>? query]) =>
      _request('GET', path, query: query);

  Future<ApiResult<dynamic>> post(String path, [Object? body]) =>
      _request('POST', path, body: body);

  Future<ApiResult<dynamic>> patch(String path, [Object? body]) =>
      _request('PATCH', path, body: body);

  Future<ApiResult<dynamic>> put(String path, [Object? body]) =>
      _request('PUT', path, body: body);

  Future<ApiResult<dynamic>> delete(String path) => _request('DELETE', path);

  Future<ApiResult<dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Object? body,
    bool retried = false,
  }) async {
    final uri = await _uri(path, query);
    late http.Response response;
    try {
      response = await _http
          .send(
            http.Request(method, uri)
              ..headers.addAll(_headers)
              ..body = body == null ? '' : jsonEncode(body),
          )
          .then(http.Response.fromStream);
    } on http.ClientException {
      throw ApiException(
        'Cannot reach the server at $baseUrl. Check the server URL and that the API is running.',
      );
    }

    Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(
        response.statusCode == 204 ? '{}' : response.body,
      ) as Map<String, dynamic>;
    } on FormatException {
      throw ApiException(
        'The server returned an unreadable response.',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode == 401 &&
        !retried &&
        path != '/auth/refresh' &&
        refreshToken != null) {
      final refreshed = await _refresh();
      if (refreshed) {
        return _request(method, path, query: query, body: body, retried: true);
      }
    }

    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        decoded['success'] == false) {
      final details = decoded['errors'];
      var message =
          decoded['message'] as String? ??
          'Request failed (${response.statusCode}).';
      if (details is List && details.isNotEmpty) {
        final first = details.first;
        if (first is Map && first['message'] != null) {
          message = '${first['message']}';
        }
      }
      throw ApiException(message, statusCode: response.statusCode);
    }

    return ApiResult<dynamic>(
      decoded['data'],
      meta: decoded['meta'] is Map
          ? Map<String, dynamic>.from(decoded['meta'] as Map)
          : null,
      message: decoded['message'] as String?,
    );
  }

  Future<bool> _refresh() async {
    try {
      final response = await _http.post(
        Uri.parse('$baseUrl/auth/refresh'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refreshToken': refreshToken}),
      );
      if (response.statusCode != 200) {
        await clearTokens();
        onAuthLost?.call();
        return false;
      }
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final data = decoded['data'] as Map<String, dynamic>;
      accessToken = data['accessToken'] as String?;
      refreshToken = data['refreshToken'] as String?;
      await _persistTokens();
      return accessToken != null;
    } on Object {
      await clearTokens();
      onAuthLost?.call();
      return false;
    }
  }

  Future<AuthTokens> login(String identifier, String password) async {
    final result = await post('/auth/login', {
      'identifier': identifier.trim(),
      'password': password,
      'rememberMe': true,
    });
    final data = result.data as Map<String, dynamic>;
    accessToken = data['accessToken'] as String?;
    refreshToken = data['refreshToken'] as String?;
    await _persistTokens();
    return AuthTokens(
      accessToken: accessToken ?? '',
      refreshToken: refreshToken ?? '',
      user: Map<String, dynamic>.from(data['user'] as Map? ?? const {}),
    );
  }

  Future<void> logout() async {
    try {
      if (refreshToken != null) {
        await post('/auth/logout', {'refreshToken': refreshToken});
      }
    } on Object {
      // Logging out locally should always succeed.
    }
    await clearTokens();
  }
}
