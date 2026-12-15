import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'models.dart';

class Session extends ChangeNotifier {
  Session(this.api, this._prefs) {
    api.onUnauthorized = (replaced) => _clear(replaced
        ? 'You were signed out because your account was used on another device.'
        : null);
    themeMode = ThemeMode.values[_prefs.getInt('theme') ?? 0];
  }

  final Api api;
  final SharedPreferences _prefs;
  AppUser? user;
  ThemeMode themeMode = ThemeMode.system;
  bool loading = true;
  String? startupError;

  /// Explains on the sign-in screen why the user was signed out.
  String? notice;
  Timer? _heartbeat;

  /// Bumped whenever listings change, so open lists reload themselves.
  int revision = 0;

  Future<void> restore() async {
    loading = true;
    startupError = null;
    notifyListeners();
    api.token = _prefs.getString('token');
    if (api.token != null) {
      try {
        user = await api.me();
        _watch();
      } on ApiError catch (e) {
        if (api.token != null) startupError = e.message;
      }
    }
    loading = false;
    notifyListeners();
  }

  Future<void> login(String email, String password) async => _start(await api.login(email, password));

  Future<void> register(Map<String, dynamic> data) async => _start(await api.register(data));

  Future<void> _start(dynamic auth) async {
    api.token = auth['token'];
    await _prefs.setString('token', api.token!);
    user = AppUser.fromJson(auth['user']);
    notice = null;
    _watch();
    notifyListeners();
  }

  Future<void> updateProfile(Map<String, dynamic> data) async {
    user = await api.updateMe(data);
    notifyListeners();
  }

  /// Checks every 15 seconds so an idle device notices a sign-in elsewhere.
  void _watch() {
    _heartbeat?.cancel();
    _heartbeat = Timer.periodic(const Duration(seconds: 15), (_) => checkSession());
  }

  Future<void> checkSession() async {
    if (user == null) return;
    try {
      await api.me();
    } on ApiError {
      // A 401 is handled by onUnauthorized. Being offline does not sign anyone out.
    }
  }

  Future<void> logout() async {
    try {
      await api.signOut();
    } on ApiError {
      // Sign out on this device even when the server cannot be reached.
    }
    _clear(null);
  }

  void _clear(String? reason) {
    _heartbeat?.cancel();
    api.token = null;
    user = null;
    startupError = null;
    notice = reason;
    _prefs.remove('token');
    notifyListeners();
  }

  void setTheme(ThemeMode mode) {
    themeMode = mode;
    _prefs.setInt('theme', mode.index);
    notifyListeners();
  }

  void listingsChanged() {
    revision++;
    notifyListeners();
  }
}
