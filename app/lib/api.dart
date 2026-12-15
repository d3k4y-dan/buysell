import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' hide Category;
import 'package:http/http.dart' as http;

import 'models.dart';

class ApiError implements Exception {
  ApiError(this.message);
  final String message;
  @override
  String toString() => message;
}

class Api {
  static const _configured = String.fromEnvironment('API_URL');

  /// The Android emulator reaches the computer running it at 10.0.2.2.
  static final String baseUrl = _configured.isNotEmpty
      ? _configured
      : defaultTargetPlatform == TargetPlatform.android
          ? 'http://10.0.2.2:8080'
          : 'http://localhost:8080';

  static String imageUrl(String path) => '$baseUrl$path';

  String? token;
  void Function(bool replaced)? onUnauthorized;

  Uri _uri(String path, [Map<String, String?>? query]) {
    final q = <String, String>{
      for (final e in (query ?? {}).entries)
        if (e.value != null && e.value!.isNotEmpty) e.key: e.value!,
    };
    return Uri.parse('$baseUrl/api$path').replace(queryParameters: q.isEmpty ? null : q);
  }

  Future<dynamic> _send(http.BaseRequest request) async {
    final isAuth = request.url.path.startsWith('/api/auth/');
    final sentToken = token;
    if (sentToken != null && !isAuth) request.headers['Authorization'] = 'Bearer $sentToken';
    final http.Response response;
    try {
      final streamed = await request.send().timeout(const Duration(seconds: 30));
      response = await http.Response.fromStream(streamed).timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw ApiError('The server took too long to respond');
    } on http.ClientException {
      throw ApiError('Cannot reach the server. Check your connection.');
    }
    if (response.statusCode == 401 && !isAuth) {
      final replaced = response.headers['www-authenticate']?.contains('session_replaced') ?? false;
      // A late reply for an earlier token must not end a newer session.
      if (sentToken == token) onUnauthorized?.call(replaced);
      throw ApiError('Please sign in again');
    }
    dynamic body;
    if (response.bodyBytes.isNotEmpty) {
      try {
        body = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        body = null;
      }
    }
    if (response.statusCode >= 400) {
      throw ApiError(body is Map && body['message'] != null
          ? body['message']
          : 'Something went wrong (${response.statusCode})');
    }
    return body;
  }

  Future<dynamic> _json(String method, String path, {Object? body, Map<String, String?>? query}) {
    final request = http.Request(method, _uri(path, query));
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    return _send(request);
  }

  Paged<T> _page<T>(dynamic j, T Function(Map<String, dynamic>) parse) =>
      Paged([for (final i in j['items']) parse(i)], j['hasMore']);

  // Account
  Future<dynamic> login(String email, String password) =>
      _json('POST', '/auth/login', body: {'email': email, 'password': password});
  Future<dynamic> register(Map<String, dynamic> data) => _json('POST', '/auth/register', body: data);
  Future<AppUser> me() async => AppUser.fromJson(await _json('GET', '/me'));
  Future<AppUser> updateMe(Map<String, dynamic> data) async =>
      AppUser.fromJson(await _json('PUT', '/me', body: data));

  Future<void> signOut() => _json('DELETE', '/me/session');

  Future<List<dynamic>> places(String q) async =>
      await _json('GET', '/places', query: {'q': q});

  // Listings
  Future<List<Category>> categories() async =>
      [for (final c in await _json('GET', '/categories')) Category.fromJson(c)];
  Future<Paged<Listing>> listings(Map<String, String?> query) async =>
      _page(await _json('GET', '/listings', query: query), Listing.fromJson);
  Future<Paged<Listing>> myListings(int page) async =>
      _page(await _json('GET', '/me/listings', query: {'page': '$page'}), Listing.fromJson);
  Future<Paged<Listing>> favorites(int page) async =>
      _page(await _json('GET', '/me/favorites', query: {'page': '$page'}), Listing.fromJson);
  Future<Listing> listing(int id) async => Listing.fromJson(await _json('GET', '/listings/$id'));
  Future<Listing> saveListing(int? id, Map<String, dynamic> data) async => Listing.fromJson(
      await _json(id == null ? 'POST' : 'PUT', id == null ? '/listings' : '/listings/$id', body: data));
  Future<void> deleteListing(int id) => _json('DELETE', '/listings/$id');
  Future<void> setSold(int id, bool v) => _json('PUT', '/listings/$id/sold', query: {'value': '$v'});
  Future<void> setFavorite(int id, bool v) =>
      _json('PUT', '/listings/$id/favorite', query: {'value': '$v'});
  Future<void> report(int id, String reason) =>
      _json('POST', '/listings/$id/report', body: {'reason': reason});
  Future<void> addImage(int id, Uint8List bytes, String filename) {
    final request = http.MultipartRequest('POST', _uri('/listings/$id/images'))
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));
    return _send(request);
  }

  Future<void> deleteImage(int id, int imageId) => _json('DELETE', '/listings/$id/images/$imageId');

  // Admin
  Future<Map<String, dynamic>> stats() async => await _json('GET', '/admin/stats');
  Future<Paged<AppUser>> adminUsers(String q, int page) async =>
      _page(await _json('GET', '/admin/users', query: {'q': q, 'page': '$page'}), AppUser.fromJson);
  Future<Paged<Listing>> adminListings(String q, int page) async =>
      _page(await _json('GET', '/admin/listings', query: {'q': q, 'page': '$page'}), Listing.fromJson);
  Future<List<dynamic>> reports() async => await _json('GET', '/admin/reports');
  Future<void> setBlocked(int id, bool v) =>
      _json('PUT', '/admin/users/$id/blocked', query: {'value': '$v'});
  Future<void> setRemoved(int id, bool v) =>
      _json('PUT', '/admin/listings/$id/removed', query: {'value': '$v'});
  Future<void> setFeatured(int id, bool v) =>
      _json('PUT', '/admin/listings/$id/featured', query: {'value': '$v'});
  Future<void> resolveReport(int id) => _json('PUT', '/admin/reports/$id/resolve');
}
