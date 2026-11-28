import 'package:flutter/material.dart';
import '../models/media_records.dart';
import '../models/plant.dart';
import 'plant_store.dart';

/// Nama dan ikon untuk tiap jenis aksi perawatan.
String careKindLabel(CareKind k) {
  switch (k) {
    case CareKind.siram:
      return 'Penyiraman';
    case CareKind.pupuk:
      return 'Pemupukan';
    case CareKind.cekMedia:
      return 'Cek media tanam';
    case CareKind.cekAir:
      return 'Cek air';
    case CareKind.panenPotong:
      return 'Panen potong';
    case CareKind.pangkas:
      return 'Pemangkasan';
    case CareKind.pantauBuah:
      return 'Pantau buah';
    case CareKind.petikBuah:
      return 'Petik buah';
  }
}

IconData careKindIcon(CareKind k) {
  switch (k) {
    case CareKind.siram:
      return Icons.water_drop;
    case CareKind.pupuk:
      return Icons.spa;
    case CareKind.cekMedia:
      return Icons.grass;
    case CareKind.cekAir:
      return Icons.opacity;
    case CareKind.panenPotong:
      return Icons.content_cut;
    case CareKind.pangkas:
      return Icons.cut;
    case CareKind.pantauBuah:
      return Icons.visibility_outlined;
    case CareKind.petikBuah:
      return Icons.shopping_basket_outlined;
  }
}

/// Rekap satu jenis aksi perawatan dalam periode.
class CareStat {
  final CareKind kind;
  int count = 0;
  DateTime lastAt;
  final Set<String> plantNames = {};
  CareStat(this.kind, this.lastAt);
}

/// Tanaman yang sudah lama tidak dirawat.
class NeglectedPlant {
  final Plant plant;
  final int daysSince;
  final bool never; // belum pernah dirawat sama sekali
  const NeglectedPlant(this.plant, this.daysSince, this.never);
}

/// Ringkasan data kebun untuk satu periode (7, 30, atau 365 hari terakhir).
class RecapSummary {
  /// Tanaman dianggap kurang diperhatikan jika tidak dirawat selama
  /// sekian hari.
  static const neglectDays = 3;

  final int days;
  final DateTime start;

  /// Tanaman yang dirawat atau baru ditanam pada periode ini.
  final List<Plant> caredPlants;
  final Map<String, int> careCounts; // plantId -> jumlah aksi pada periode
  final int careActions;
  final List<CareStat> careStats;
  final List<NeglectedPlant> neglected;
  final List<HarvestRecord> harvests; // terbaru dulu
  final List<DeathRecord> deaths; // terbaru dulu
  final List<PhotoEntry> photos; // dalam periode, terbaru dulu
  final Plant? favorite;
  final int favoriteCount;
  final PhotoEntry? favoritePhoto;

  const RecapSummary._({
    required this.days,
    required this.start,
    required this.caredPlants,
    required this.careCounts,
    required this.careActions,
    required this.careStats,
    required this.neglected,
    required this.harvests,
    required this.deaths,
    required this.photos,
    required this.favorite,
    required this.favoriteCount,
    required this.favoritePhoto,
  });

  factory RecapSummary.compute(int days) {
    final now = DateTime.now();
    final start = now.subtract(Duration(days: days));
    final plants = plantStore.plants;

    final counts = <String, int>{};
    final cared = <Plant>[];
    final stats = <CareKind, CareStat>{};

    for (final p in plants) {
      final inPeriod = p.logs.where((l) => l.at.isAfter(start)).toList();
      counts[p.id] = inPeriod.length;
      if (inPeriod.isNotEmpty || p.plantedAt.isAfter(start)) cared.add(p);
      for (final l in inPeriod) {
        final s = stats.putIfAbsent(l.kind, () => CareStat(l.kind, l.at));
        s.count++;
        s.plantNames.add(p.name);
        if (l.at.isAfter(s.lastAt)) s.lastAt = l.at;
      }
    }
    cared.sort((a, b) => counts[b.id]!.compareTo(counts[a.id]!));
    final careList = stats.values.toList()
      ..sort((a, b) => b.count.compareTo(a.count));

    // Tanaman favorit: yang paling sering dirawat pada periode ini.
    Plant? fav;
    var favCount = 0;
    for (final p in plants) {
      final c = counts[p.id]!;
      if (c > favCount) {
        fav = p;
        favCount = c;
      }
    }

    // Tanaman yang kurang diperhatikan.
    final neglected = <NeglectedPlant>[];
    for (final p in plants) {
      DateTime? last;
      for (final l in p.logs) {
        if (last == null || l.at.isAfter(last)) last = l.at;
      }
      final d = now.difference(last ?? p.plantedAt).inDays;
      if (d >= neglectDays) neglected.add(NeglectedPlant(p, d, last == null));
    }
    neglected.sort((a, b) => b.daysSince.compareTo(a.daysSince));

    final harvests =
        plantStore.harvests.where((h) => h.at.isAfter(start)).toList().reversed.toList();
    final deaths =
        plantStore.deaths.where((d) => d.at.isAfter(start)).toList().reversed.toList();
    final photos = plantStore.photos.where((p) => p.at.isAfter(start)).toList()
      ..sort((a, b) => b.at.compareTo(a.at));

    return RecapSummary._(
      days: days,
      start: start,
      caredPlants: cared,
      careCounts: counts,
      careActions: plantStore.activityBetween(start),
      careStats: careList,
      neglected: neglected,
      harvests: harvests,
      deaths: deaths,
      photos: photos,
      favorite: fav,
      favoriteCount: favCount,
      favoritePhoto: fav == null ? null : plantStore.latestPhotoOf(fav.id),
    );
  }
}