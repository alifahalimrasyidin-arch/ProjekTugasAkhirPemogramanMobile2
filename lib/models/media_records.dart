import 'dart:convert';
import 'dart:typed_data';
import 'plant.dart';

/// Satu foto tanaman. Gambar disimpan sebagai teks base64 di Firestore
/// (users/{uid}/photos/{id}) karena Cloud Storage tidak tersedia di paket gratis.
/// Foto tetap tersimpan walau tanamannya sudah dihapus, supaya muncul di Rekap.
class PhotoEntry {
  final String id;
  final String plantId;
  final String plantName;
  final String plantType;
  final PlantCategory category;
  final DateTime at;
  final Uint8List bytes;

  PhotoEntry({
    String? id,
    required this.plantId,
    required this.plantName,
    required this.plantType,
    required this.category,
    DateTime? at,
    required this.bytes,
  })  : id = id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        at = at ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'plantId': plantId,
        'plantName': plantName,
        'plantType': plantType,
        'category': category.name,
        'at': at.millisecondsSinceEpoch,
        'data': base64Encode(bytes),
      };

  factory PhotoEntry.fromMap(Map<String, dynamic> m) => PhotoEntry(
        id: m['id'] as String?,
        plantId: m['plantId'] as String,
        plantName: m['plantName'] as String,
        plantType: (m['plantType'] as String?) ?? '',
        category: PlantCategory.values.byName(m['category'] as String),
        at: DateTime.fromMillisecondsSinceEpoch((m['at'] as num).toInt()),
        bytes: base64Decode(m['data'] as String),
      );
}

/// Catatan tanaman mati. Hanya dibuat jika tanaman dihapus setelah minimal
/// hari ke-7 perawatan. Yang dihapus lebih awal dianggap salah input.
class DeathRecord {
  final String id;
  final String plantId;
  final String name;
  final String type;
  final PlantCategory category;
  final DateTime plantedAt;
  final DateTime at;
  final int careCount;

  DeathRecord({
    String? id,
    required this.plantId,
    required this.name,
    required this.type,
    required this.category,
    required this.plantedAt,
    DateTime? at,
    required this.careCount,
  })  : id = id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        at = at ?? DateTime.now();

  /// Lama tanaman dirawat sebelum dihapus, dalam hari.
  int get careDays => at.difference(plantedAt).inDays + 1;

  Map<String, dynamic> toMap() => {
        'id': id,
        'plantId': plantId,
        'name': name,
        'type': type,
        'category': category.name,
        'plantedAt': plantedAt.millisecondsSinceEpoch,
        'at': at.millisecondsSinceEpoch,
        'careCount': careCount,
      };

  factory DeathRecord.fromMap(Map<String, dynamic> m) => DeathRecord(
        id: m['id'] as String?,
        plantId: (m['plantId'] as String?) ?? '',
        name: m['name'] as String,
        type: (m['type'] as String?) ?? '',
        category: PlantCategory.values.byName(m['category'] as String),
        plantedAt:
            DateTime.fromMillisecondsSinceEpoch((m['plantedAt'] as num).toInt()),
        at: DateTime.fromMillisecondsSinceEpoch((m['at'] as num).toInt()),
        careCount: (m['careCount'] as num?)?.toInt() ?? 0,
      );
}