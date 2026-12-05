class CategoryTicketCount {
  const CategoryTicketCount({
    required this.categoryId,
    required this.categoryName,
    required this.count,
  });

  final int categoryId;
  final String categoryName;
  final int count;
}

class MonitoringStats {
  const MonitoringStats({
    required this.totalTickets,
    required this.baruCount,
    required this.diprosesCount,
    required this.selesaiCount,
    required this.ditutupCount,
    required this.totalSupports,
    required this.byCategory,
  });

  final int totalTickets;
  final int baruCount;
  final int diprosesCount;
  final int selesaiCount;
  final int ditutupCount;
  final int totalSupports;
  final List<CategoryTicketCount> byCategory;
}

class UserTicketStats {
  const UserTicketStats({
    required this.submittedCount,
    required this.supportedCount,
    required this.completedCount,
  });

  final int submittedCount;
  final int supportedCount;
  final int completedCount;
}
