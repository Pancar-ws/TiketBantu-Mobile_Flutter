import '../models/user.dart';

abstract interface class UserRepository {
  Future<User?> getUserById(int id);

  Future<List<User>> getAllUsers();
}
