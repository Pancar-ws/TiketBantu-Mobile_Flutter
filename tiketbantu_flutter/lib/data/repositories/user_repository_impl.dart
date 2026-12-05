import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/constants/role.dart';
import '../../domain/models/user.dart';
import '../../domain/repositories/user_repository.dart';
import '../local/app_database.dart' as db;

class UserRepositoryImpl implements UserRepository {
  UserRepositoryImpl(this._db);

  final db.AppDatabase _db;

  @override
  Future<User?> getUserById(int id) async {
    final row = await (_db.select(_db.users)..where((u) => u.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return null;
    return _mapRow(row);
  }

  @override
  Future<List<User>> getAllUsers() async {
    final rows = await _db.select(_db.users).get();
    return rows.map(_mapRow).toList();
  }

  @override
  Future<User> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || password.isEmpty) {
      throw ArgumentError('Email dan kata sandi wajib diisi.');
    }

    final row = await (_db.select(_db.users)
          ..where((u) => u.email.lower().equals(normalizedEmail)))
        .getSingleOrNull();
    if (row == null) {
      throw StateError('Email atau kata sandi tidak sesuai.');
    }

    if (!row.isActive) {
      throw StateError('Akun Anda sedang dinonaktifkan oleh Admin.');
    }

    final hashed = _hashPassword(password);
    if (row.passwordHash != password && row.passwordHash != hashed) {
      throw StateError('Email atau kata sandi tidak sesuai.');
    }

    return _mapRow(row);
  }

  @override
  Future<User> registerPelapor({
    required String name,
    required String email,
    String? nimNip,
    required String password,
  }) {
    return _createUser(
      name: name,
      email: email,
      nimNip: nimNip,
      password: password,
      role: Role.pelapor,
    );
  }

  @override
  Future<User> createUserByAdmin({
    required String name,
    required String email,
    String? nimNip,
    required String password,
    required Role role,
  }) {
    return _createUser(
      name: name,
      email: email,
      nimNip: nimNip,
      password: password,
      role: role,
    );
  }

  @override
  Future<void> setUserActive({
    required int userId,
    required bool isActive,
  }) async {
    final updated = await (_db.update(_db.users)
          ..where((u) => u.id.equals(userId)))
        .write(db.UsersCompanion(isActive: Value(isActive)));
    if (updated == 0) {
      throw StateError('Pengguna tidak ditemukan.');
    }
  }

  Future<User> _createUser({
    required String name,
    required String email,
    String? nimNip,
    required String password,
    required Role role,
  }) async {
    final trimmedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();
    final trimmedNimNip = nimNip?.trim();

    if (trimmedName.isEmpty) {
      throw ArgumentError('Nama lengkap wajib diisi.');
    }
    if (normalizedEmail.isEmpty || !normalizedEmail.contains('@')) {
      throw ArgumentError('Format email tidak valid.');
    }
    if (password.length < 6) {
      throw ArgumentError('Kata sandi minimal 6 karakter.');
    }

    final existing = await (_db.select(_db.users)
          ..where((u) => u.email.lower().equals(normalizedEmail)))
        .getSingleOrNull();
    if (existing != null) {
      throw StateError('Email sudah terdaftar.');
    }

    final id = await _db.into(_db.users).insert(
          db.UsersCompanion.insert(
            name: trimmedName,
            email: normalizedEmail,
            nimNip: Value(
              trimmedNimNip == null || trimmedNimNip.isEmpty
                  ? null
                  : trimmedNimNip,
            ),
            passwordHash: _hashPassword(password),
            role: role.dbValue,
          ),
        );

    final created = await getUserById(id);
    if (created == null) {
      throw StateError('Gagal memuat data pengguna yang baru dibuat.');
    }
    return created;
  }

  User _mapRow(db.User row) {
    return User(
      id: row.id,
      name: row.name,
      email: row.email,
      nimNip: row.nimNip,
      role: Role.fromDb(row.role),
      isActive: row.isActive,
    );
  }

  String _hashPassword(String password) {
    final bytes = utf8.encode('tiketbantu:$password');
    return base64Encode(bytes);
  }
}
