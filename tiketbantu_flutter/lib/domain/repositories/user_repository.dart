import '../../core/constants/role.dart';
import '../models/user.dart';

abstract interface class UserRepository {
  Future<User?> getUserById(int id);

  Future<List<User>> getAllUsers();

  Future<User> login({
    required String email,
    required String password,
  });

  Future<User> registerPelapor({
    required String name,
    required String email,
    String? nimNip,
    required String password,
  });

  Future<User> createUserByAdmin({
    required String name,
    required String email,
    String? nimNip,
    required String password,
    required Role role,
  });

  Future<void> setUserActive({
    required int userId,
    required bool isActive,
  });
}
