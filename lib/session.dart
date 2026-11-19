import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';
import 'models.dart';

/// Login ki sthiti — token + user profile phone par surakshit rehta hai.
class Session extends ChangeNotifier {
  String? token;
  AppUser? user;
  bool _loaded = false;

  bool get isLoggedIn => token != null && user != null;
  bool get isPaid => user != null && user!.plan != 'free';
  bool get loaded => _loaded;

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      token = p.getString('session_token');
      final uj = p.getString('session_user');
      if (uj != null) user = AppUser.fromJson(jsonDecode(uj));
      if (token != null && user == null) {
        token = null; // aadha data — saaf kar do
      }
    } catch (_) {}
    apiAuthToken = token;
    _loaded = true;
    notifyListeners();
    // Background me profile taaza kar lo (token purana ho to logout)
    if (isLoggedIn) refresh();
  }

  Future<void> refresh() async {
    if (token == null) return;
    try {
      user = await fetchMe(token!);
      final p = await SharedPreferences.getInstance();
      await p.setString('session_user', jsonEncode(user!.toJson()));
      notifyListeners();
    } on ApiException catch (e) {
      if (e.message.contains('Login')) await logout(localOnly: true);
    } catch (_) {}
  }

  Future<void> setLogin(String newToken, AppUser newUser) async {
    token = newToken;
    apiAuthToken = newToken;
    user = newUser;
    final p = await SharedPreferences.getInstance();
    await p.setString('session_token', newToken);
    await p.setString('session_user', jsonEncode(newUser.toJson()));
    notifyListeners();
  }

  Future<void> setUser(AppUser newUser) async {
    user = newUser;
    final p = await SharedPreferences.getInstance();
    await p.setString('session_user', jsonEncode(newUser.toJson()));
    notifyListeners();
  }

  Future<void> logout({bool localOnly = false}) async {
    final t = token;
    token = null;
    apiAuthToken = null;
    user = null;
    final p = await SharedPreferences.getInstance();
    await p.remove('session_token');
    await p.remove('session_user');
    notifyListeners();
    if (!localOnly && t != null) apiLogout(t);
  }
}

final session = Session();
