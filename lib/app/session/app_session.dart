import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:leafeat_mobile/app/session/user_mode.dart';
import 'package:leafeat_mobile/core/network/api_client.dart';
import 'package:leafeat_mobile/features/auth/data/auth_repository.dart';
import 'package:leafeat_mobile/features/auth/data/auth_user.dart';
import 'package:leafeat_mobile/features/customer/data/food_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

export 'package:leafeat_mobile/app/session/user_mode.dart';

class AppSession extends ChangeNotifier {
  AppSession({
    ApiClient? apiClient,
    FlutterSecureStorage? secureStorage,
    this.enablePersistence = true,
  })  : apiClient = apiClient ?? ApiClient(),
        _secureStorage = secureStorage ?? const FlutterSecureStorage() {
    authRepository = AuthRepository(this.apiClient);
  }

  static const _tokenKey = 'auth_token';
  static const _userKey = 'auth_user';
  static const _confirmFavoriteRemovalKey = 'confirm_favorite_removal';

  SharedPreferencesAsync get _preferences => SharedPreferencesAsync();

  final ApiClient apiClient;
  final FlutterSecureStorage _secureStorage;
  final bool enablePersistence;
  late final AuthRepository authRepository;
  UserMode _mode = UserMode.guest;
  String? _token;
  AuthUser? _user;
  bool _restored = false;
  bool _confirmFavoriteRemoval = true;
  FoodPreferences? _foodPreferences;

  UserMode get mode => _mode;
  String? get token => _token;
  AuthUser? get user => _user;
  bool get restored => _restored;
  bool get confirmFavoriteRemoval => _confirmFavoriteRemoval;
  FoodPreferences? get foodPreferences => _foodPreferences;

  bool get isAuthenticated => _mode != UserMode.guest;

  Future<void> restore() async {
    if (!enablePersistence) {
      _restored = true;
      notifyListeners();
      return;
    }

    try {
      _confirmFavoriteRemoval =
          await _preferences.getBool(_confirmFavoriteRemovalKey) ?? true;

      var token = await _secureStorage.read(key: _tokenKey);
      var userJson = await _secureStorage.read(key: _userKey);

      // Migra uma sessão criada por versões antigas sem manter uma cópia
      // do token no SharedPreferences.
      if (token == null || userJson == null) {
        final legacyToken = await _preferences.getString(_tokenKey);
        final legacyUserJson = await _preferences.getString(_userKey);
        if (legacyToken != null && legacyUserJson != null) {
          await _secureStorage.write(key: _tokenKey, value: legacyToken);
          await _secureStorage.write(key: _userKey, value: legacyUserJson);
          await _preferences.remove(_tokenKey);
          await _preferences.remove(_userKey);
          token = legacyToken;
          userJson = legacyUserJson;
        }
      }

      if (token != null && userJson != null) {
        _token = token;
        _user = AuthUser.fromJson(
          jsonDecode(userJson) as Map<String, dynamic>,
        );
        _mode = _user!.role;
      } else {
        await _secureStorage.delete(key: _tokenKey);
        await _secureStorage.delete(key: _userKey);
      }
    } catch (_) {
      _token = null;
      _user = null;
      _mode = UserMode.guest;
    }

    _restored = true;
    notifyListeners();
  }

  Future<void> setConfirmFavoriteRemoval(bool value) async {
    if (_confirmFavoriteRemoval == value) return;
    _confirmFavoriteRemoval = value;
    if (enablePersistence) {
      await _preferences.setBool(_confirmFavoriteRemovalKey, value);
    }
    notifyListeners();
  }

  void setFoodPreferences(FoodPreferences preferences) {
    if (_foodPreferences == preferences) return;
    _foodPreferences = preferences;
    notifyListeners();
  }

  Future<void> authenticate(AuthResult result) async {
    _token = result.token;
    _user = result.user;
    _mode = result.user.role;
    _foodPreferences = null;

    if (enablePersistence) {
      try {
        await _secureStorage.write(key: _tokenKey, value: result.token);
        await _secureStorage.write(
          key: _userKey,
          value: jsonEncode(result.user.toJson()),
        );
        await _preferences.remove(_tokenKey);
        await _preferences.remove(_userKey);
      } catch (_) {
        // A sessão continua apenas em memória quando o armazenamento seguro
        // não estiver disponível; nunca voltamos a persistir o token sem cifra.
      }
    }
    notifyListeners();
  }

  Future<void> updateUser(AuthUser user) async {
    _user = user;
    _mode = user.role;
    if (enablePersistence) {
      try {
        await _secureStorage.write(
          key: _userKey,
          value: jsonEncode(user.toJson()),
        );
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> logout() async {
    _token = null;
    _user = null;
    _mode = UserMode.guest;
    _foodPreferences = null;
    if (enablePersistence) {
      try {
        await _secureStorage.delete(key: _tokenKey);
        await _secureStorage.delete(key: _userKey);
      } catch (_) {}
      await _preferences.remove(_tokenKey);
      await _preferences.remove(_userKey);
    }
    notifyListeners();
  }

  void switchMode(UserMode mode) {
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();
  }

  @override
  void dispose() {
    apiClient.close();
    super.dispose();
  }
}

class AppSessionScope extends InheritedNotifier<AppSession> {
  const AppSessionScope({
    required AppSession notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static AppSession watch(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppSessionScope>();
    assert(scope != null, 'AppSessionScope não encontrado.');
    return scope!.notifier!;
  }

  static AppSession read(BuildContext context) {
    final element =
        context.getElementForInheritedWidgetOfExactType<AppSessionScope>();
    final scope = element?.widget as AppSessionScope?;
    assert(scope != null, 'AppSessionScope não encontrado.');
    return scope!.notifier!;
  }

  static AppSession? maybeRead(BuildContext context) {
    final element =
        context.getElementForInheritedWidgetOfExactType<AppSessionScope>();
    final scope = element?.widget as AppSessionScope?;
    return scope?.notifier;
  }
}
