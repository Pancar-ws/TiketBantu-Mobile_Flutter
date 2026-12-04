enum Role {
  pelapor('PELAPOR', 'Pelapor'),
  agen('AGEN', 'Agen'),
  admin('ADMIN', 'Admin');

  const Role(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static Role fromDb(String value) {
    switch (value.toUpperCase()) {
      case 'AGEN':
        return Role.agen;
      case 'ADMIN':
        return Role.admin;
      case 'PELAPOR':
      default:
        return Role.pelapor;
    }
  }
}
