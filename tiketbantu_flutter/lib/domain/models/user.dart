import '../../core/constants/role.dart';

class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    this.nimNip,
    required this.role,
    this.isActive = true,
  });

  final int id;
  final String name;
  final String email;
  final String? nimNip;
  final Role role;
  final bool isActive;
}
