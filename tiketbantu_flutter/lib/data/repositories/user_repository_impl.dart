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
    return User(
      id: row.id,
      name: row.name,
      email: row.email,
      nimNip: row.nimNip,
      role: Role.fromDb(row.role),
      isActive: row.isActive,
    );
  }

  @override
  Future<List<User>> getAllUsers() async {
    final rows = await _db.select(_db.users).get();
    return rows
        .map(
          (row) => User(
            id: row.id,
            name: row.name,
            email: row.email,
            nimNip: row.nimNip,
            role: Role.fromDb(row.role),
            isActive: row.isActive,
          ),
        )
        .toList();
  }
}
