import 'package:flutter/foundation.dart';

import 'api_client.dart';
import '../models/models.dart';

class Session extends ChangeNotifier {
  Session(this.api);

  final ApiClient api;

  AuthUser? user;
  bool restoring = true;
  bool busy = false;
  String? error;

  bool get isSignedIn => user != null;

  Future<void> restore() async {
    restoring = true;
    notifyListeners();
    await api.init();
    if (api.accessToken != null) {
      try {
        final result = await api.get('/auth/me');
        user = AuthUser.fromMe(result.data as Map<String, dynamic>);
      } on Object {
        await api.clearTokens();
      }
    }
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
    await api.logout();
    user = null;
    error = null;
    notifyListeners();
  }

  Future<void> reloadUser() async {
    try {
      final result = await api.get('/auth/me');
      user = AuthUser.fromMe(result.data as Map<String, dynamic>);
      notifyListeners();
    } on Object {
      // Keep the cached user if a refresh fails.
    }
  }
}
