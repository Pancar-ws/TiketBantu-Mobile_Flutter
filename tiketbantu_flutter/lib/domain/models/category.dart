class Category {
  const Category({
    required this.id,
    required this.name,
    this.isDeleted = false,
  });

  final int id;
  final String name;
  final bool isDeleted;
}
