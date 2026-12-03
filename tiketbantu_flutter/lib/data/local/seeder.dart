import 'package:drift/drift.dart';

import 'app_database.dart';

class DatabaseSeeder {
  const DatabaseSeeder._();

  static Future<void> seedIfEmpty(AppDatabase db) async {
    final existingUsers = await db.select(db.users).get();
    if (existingUsers.isNotEmpty) return;

    await db.transaction(() async {
      // 1. Seed Users (Pelapor, Agen, Admin)
      final pelapor1Id = await db.into(db.users).insert(
            UsersCompanion.insert(
              name: 'Budi Santoso',
              email: 'budi.santoso@kampus.ac.id',
              nimNip: const Value('H1D024001'),
              passwordHash: 'hash_pelapor_1',
              role: 'PELAPOR',
            ),
          );
      final pelapor2Id = await db.into(db.users).insert(
            UsersCompanion.insert(
              name: 'Siti Aminah',
              email: 'siti.aminah@kampus.ac.id',
              nimNip: const Value('H1D024002'),
              passwordHash: 'hash_pelapor_2',
              role: 'PELAPOR',
            ),
          );
      final satriaId = await db.into(db.users).insert(
            UsersCompanion.insert(
              name: 'Satria Pratama',
              email: 'satria@kampus.ac.id',
              nimNip: const Value('H1D024022'),
              passwordHash: 'hash_satria',
              role: 'PELAPOR',
            ),
          );
      final agenId = await db.into(db.users).insert(
            UsersCompanion.insert(
              name: 'Agus Teknisi',
              email: 'agus.agen@kampus.ac.id',
              nimNip: const Value('198901012015041001'),
              passwordHash: 'hash_agen_1',
              role: 'AGEN',
            ),
          );
      final adminId = await db.into(db.users).insert(
            UsersCompanion.insert(
              name: 'Admin Sarpras',
              email: 'admin.sarpras@kampus.ac.id',
              nimNip: const Value('198505052010011002'),
              passwordHash: 'hash_admin_1',
              role: 'ADMIN',
            ),
          );

      // 2. Seed Categories (3 aktif, 1 soft-deleted untuk uji filter)
      final catItId = await db.into(db.categories).insert(
            CategoriesCompanion.insert(name: 'Teknologi & IT'),
          );
      final catRoomId = await db.into(db.categories).insert(
            CategoriesCompanion.insert(name: 'Fasilitas Ruangan'),
          );
      final catInfraId = await db.into(db.categories).insert(
            CategoriesCompanion.insert(name: 'Infrastruktur Umum'),
          );
      await db.into(db.categories).insert(
            CategoriesCompanion.insert(
              name: 'Kategori Arsip (Nonaktif)',
              deletedAt: Value(DateTime.now().millisecondsSinceEpoch),
            ),
          );

      final now = DateTime.now();
      final userIds = [pelapor1Id, pelapor2Id, satriaId, agenId, adminId];
      final categories = [catItId, catRoomId, catInfraId];

      final sampleSeeds = [
        (
          'Proyektor Ruang E.201 Mati Total',
          'Proyektor tidak menampilkan gambar saat perkuliahan pagi dimulai, kabel HDMI sudah dicoba ganti namun tetap tidak ada sinyal.',
          catItId,
          'Gedung E',
          '2',
          'E.201',
          'BARU',
          null,
          4,
        ),
        (
          'AC Ruang Lab Jaringan Bocor Parah',
          'Air menetes cukup deras dari unit AC dekat rak server sehingga lantai licin dan berisiko mengenai perangkat praktikum.',
          catRoomId,
          'Gedung F',
          '3',
          'Lab Jaringan',
          'DIPROSES',
          agenId,
          5,
        ),
        (
          'Wi-Fi Eduroam Putus-putus di Perpustakaan',
          'Koneksi Wi-Fi sering terputus setiap 5 menit di area baca lantai 2 sejak kemarin siang.',
          catItId,
          'Perpustakaan Pusat',
          '2',
          'Area Baca Timur',
          'BARU',
          null,
          3,
        ),
        (
          'Lampu Koridor Lantai 1 Gedung A Padam',
          'Tiga lampu LED di koridor utama mati sehingga lorong menjadi gelap saat sore dan malam hari.',
          catInfraId,
          'Gedung A',
          '1',
          'Koridor Utama',
          'SELESAI',
          agenId,
          4,
        ),
        (
          'Kran Air Toilet Pria Lantai 2 Rusak',
          'Kran wastafel paling kanan terus mengalir dan tidak bisa ditutup rapat.',
          catInfraId,
          'Gedung C',
          '2',
          'Toilet Pria',
          'DITUTUP',
          agenId,
          1,
        ),
        (
          'Kursi Kuliah Banyak yang Patah Bautnya',
          'Sekitar 6 kursi lipat di baris belakang goyang dan sandarannya lepas.',
          catRoomId,
          'Gedung B',
          '1',
          'B.104',
          'DIPROSES',
          agenId,
          2,
        ),
      ];

      // Insert 30 tickets (6 detailed + 24 generated) for pagination testing
      for (var i = 0; i < 30; i++) {
        final isDetailed = i < sampleSeeds.length;
        final seed = isDetailed ? sampleSeeds[i] : null;
        final createdAt = now.subtract(Duration(hours: (i + 1) * 3));
        final reporter = [pelapor1Id, pelapor2Id, satriaId][i % 3];
        final status = seed?.$7 ??
            (i % 5 == 0
                ? 'SELESAI'
                : i % 7 == 0
                    ? 'DITUTUP'
                    : i % 2 == 0
                        ? 'DIPROSES'
                        : 'BARU');
        final assignedAgent =
            (status == 'DIPROSES' || status == 'SELESAI' || status == 'DITUTUP')
                ? agenId
                : null;

        final ticketId = await db.into(db.tickets).insert(
              TicketsCompanion.insert(
                title: seed?.$1 ??
                    'Gangguan Fasilitas Kampus #${i + 1} (${status.toLowerCase()})',
                description: seed?.$2 ??
                    'Laporan kondisi fasilitas kampus ke-${i + 1} yang membutuhkan perhatian tim sarana dan prasarana agar kegiatan akademik berjalan lancar.',
                categoryId: seed?.$3 ?? categories[i % categories.length],
                locationBuilding: seed?.$4 ?? 'Gedung ${String.fromCharCode(65 + (i % 5))}',
                locationFloor: seed?.$5 ?? '${(i % 3) + 1}',
                locationRoom: seed?.$6 ?? 'Ruang ${(i % 3) + 1}0${(i % 9) + 1}',
                status: status,
                reporterId: reporter,
                agentId: Value(assignedAgent),
                createdAt: createdAt.millisecondsSinceEpoch,
                updatedAt: createdAt
                    .add(const Duration(minutes: 45))
                    .millisecondsSinceEpoch,
              ),
            );

        // Status history
        await db.into(db.ticketStatusHistories).insert(
              TicketStatusHistoriesCompanion.insert(
                ticketId: ticketId,
                status: 'BARU',
                changedById: Value(reporter),
                changedAt: createdAt.millisecondsSinceEpoch,
              ),
            );
        if (status == 'DIPROSES' || status == 'SELESAI' || status == 'DITUTUP') {
          await db.into(db.ticketStatusHistories).insert(
                TicketStatusHistoriesCompanion.insert(
                  ticketId: ticketId,
                  status: 'DIPROSES',
                  changedById: Value(agenId),
                  changedAt: createdAt
                      .add(const Duration(minutes: 30))
                      .millisecondsSinceEpoch,
                ),
              );
        }
        if (status == 'SELESAI' || status == 'DITUTUP') {
          await db.into(db.ticketStatusHistories).insert(
                TicketStatusHistoriesCompanion.insert(
                  ticketId: ticketId,
                  status: status,
                  changedById: Value(agenId),
                  changedAt: createdAt
                      .add(const Duration(hours: 2))
                      .millisecondsSinceEpoch,
                ),
              );
        }

        // Supports (skip reporter himself per rule FR-3.5.5)
        final targetSupports = seed?.$9 ?? (i % 4);
        var added = 0;
        for (final uid in userIds) {
          if (added >= targetSupports) break;
          if (uid == reporter || uid == adminId) continue;
          await db.into(db.ticketSupports).insert(
                TicketSupportsCompanion.insert(
                  ticketId: ticketId,
                  userId: uid,
                  createdAt: createdAt
                      .add(Duration(minutes: 5 + added))
                      .millisecondsSinceEpoch,
                ),
              );
          added++;
        }

        // Seed initial comments on first few tickets
        if (i < 4) {
          await db.into(db.comments).insert(
                CommentsCompanion.insert(
                  ticketId: ticketId,
                  userId: pelapor2Id,
                  content: 'Saya juga mengalami kendala yang sama di ruangan ini.',
                  createdAt: createdAt
                      .add(const Duration(minutes: 15))
                      .millisecondsSinceEpoch,
                ),
              );
          if (assignedAgent != null) {
            await db.into(db.comments).insert(
                  CommentsCompanion.insert(
                    ticketId: ticketId,
                    userId: agenId,
                    content:
                        'Terima kasih laporannya, teknisi sedang menuju lokasi untuk pengecekan.',
                    createdAt: createdAt
                        .add(const Duration(minutes: 35))
                        .millisecondsSinceEpoch,
                  ),
                );
          }
        }
      }
    });
  }
}
