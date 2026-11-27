import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../db/database_helper.dart';
import '../models/user.dart';


class AuthService {
  static const _sessionKey = 'current_user_id';


  static String hashPassword(String password) {
    return sha256.convert(utf8.encode(password)).toString();
  }

  static Future<String?> register(String username, String password) async {
    final name = username.trim();
    final db = DatabaseHelper.instance;

    final existing = await db.getUserByUsername(name);
    if (existing != null) {
      return 'Користувач з таким логіном вже існує';
    }

    final id = await db.insertUser(User(
      username: name,
      passwordHash: hashPassword(password),
      createdAt: DateTime.now().toIso8601String(),
    ));
    await _saveSession(id);
    return null;
  }

  static Future<String?> login(String username, String password) async {
    final user = await DatabaseHelper.instance.getUserByUsername(username.trim());
    if (user == null || user.passwordHash != hashPassword(password)) {
      return 'Неправильний логін або пароль';
    }
    await _saveSession(user.id!);
    return null;
  }

  static Future<User?> currentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt(_sessionKey);
    if (id == null) return null;
    return DatabaseHelper.instance.getUserById(id);
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }


  static Future<String?> deleteAccount(String password) async {
    final user = await currentUser();
    if (user == null) return 'Ви не авторизовані';
    if (user.passwordHash != hashPassword(password)) {
      return 'Неправильний пароль';
    }

    final db = DatabaseHelper.instance;
    // видаляємо файли постерів з пристрою
    final movies = await db.getMovies(userId: user.id!);
    for (final m in movies) {
      if (m.posterPath != null) {
        final file = File(m.posterPath!);
        if (await file.exists()) await file.delete();
      }
    }

    await db.deleteUser(user.id!);
    await logout();
    return null;
  }

  static Future<void> _saveSession(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_sessionKey, userId);
  }
}
