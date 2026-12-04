enum TicketStatus {
  baru('BARU', 'Baru'),
  diproses('DIPROSES', 'Diproses'),
  selesai('SELESAI', 'Selesai'),
  ditutup('DITUTUP', 'Ditutup');

  const TicketStatus(this.dbValue, this.label);

  final String dbValue;
  final String label;

  bool get isCompleted =>
      this == TicketStatus.selesai || this == TicketStatus.ditutup;

  List<TicketStatus> get allowedNextFromAgentDropdown {
    switch (this) {
      case TicketStatus.diproses:
        return const [TicketStatus.selesai, TicketStatus.ditutup];
      case TicketStatus.baru:
      case TicketStatus.selesai:
      case TicketStatus.ditutup:
        return const [];
    }
  }

  bool canTransitionTo(TicketStatus next) {
    switch (this) {
      case TicketStatus.baru:
        return next == TicketStatus.diproses;
      case TicketStatus.diproses:
        return next == TicketStatus.selesai || next == TicketStatus.ditutup;
      case TicketStatus.selesai:
      case TicketStatus.ditutup:
        return false;
    }
  }

  static TicketStatus fromDb(String value) {
    switch (value.toUpperCase()) {
      case 'DIPROSES':
        return TicketStatus.diproses;
      case 'SELESAI':
        return TicketStatus.selesai;
      case 'DITUTUP':
        return TicketStatus.ditutup;
      case 'BARU':
      default:
        return TicketStatus.baru;
    }
  }
}
