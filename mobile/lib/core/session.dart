import 'package:flutter/foundation.dart';

import 'api_client.dart';
import '../models/models.dart';

class Session extends ChangeNotifier {
  Session(this.api) {
    api.onAuthLost = _handleAuthLost;
  }

  final ApiClient api;

  AuthUser? user;
  bool restoring = true;
  bool busy = false;
  String? error;

  bool get isSignedIn => user != null;

  void _handleAuthLost() {
    user = null;
    error = 'Your session expired. Please sign in again.';
    notifyListeners();
  }

  Future<void> restore() async {
    // `restoring` is already true on first build, so no notification is needed
    // here; notifying synchronously from AuthGate.initState throws in Flutter 3.
    restoring = true;
    await api.init();
    if (api.accessToken != null) {
      try {
        await api.ensureFreshAccessToken();
        if (api.accessToken != null) {
          final result = await api.get('/auth/me');
          user = AuthUser.fromMe(result.data as Map<String, dynamic>);
        }
      } on Object {
        await api.clearTokens();
      }
    }
    error = null;
    restoring = false;
    notifyListeners();
  }

  Future<bool> signIn(String identifier, String password) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final tokens = await api.login(identifier, password);
      user = AuthUser.fromLogin(tokens.user);
      return true;
    } on ApiException catch (exception) {
      error = exception.message;
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    busy = true;
    notifyListeners();
    try {
      await api.logout();
    } finally {
      user = null;
      error = null;
      busy = false;
      notifyListeners();
    }
  }

  Future<void> reloadUser() async {
    try {
      final result = await api.get('/auth/me');
      user = AuthUser.fromMe(result.data as Map<String, dynamic>);
      error = null;
      notifyListeners();
    } on Object {
      // The cached user is kept; screens show their own load errors.
    }
  }
}
