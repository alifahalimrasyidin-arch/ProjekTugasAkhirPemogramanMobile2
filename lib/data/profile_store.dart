import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart' show XFile;

/// Data profil pengguna yang sedang masuk.
/// Nama, email, dan foto bawaan berasal dari akun Firebase (email atau Google).
/// Foto profil pilihan pengguna disimpan di Firestore: users/{uid}/meta/profile.
class ProfileStore extends ChangeNotifier {
  String? uid;
  String name = 'User';
  String email = '';
  String? photoUrl; // foto dari akun Google, null untuk akun email
  Uint8List? photoBytes; // foto profil pilihan pengguna, null = belum ada

  DocumentReference<Map<String, dynamic>>? get _profileDoc => uid == null
      ? null
      : FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('meta')
          .doc('profile');

  /// Isi profil dari akun Firebase yang baru login.
  void loadFromUser(User user) {
    uid = user.uid;
    name = (user.displayName == null || user.displayName!.trim().isEmpty)
        ? (user.email?.split('@').first ?? 'User')
        : user.displayName!;
    email = user.email ?? '';
    photoUrl = user.photoURL;
    notifyListeners();
  }

  /// Muat foto profil dari Firestore.
  Future<void> loadPhoto(String userId) async {
    uid = userId;
    try {
      final doc = await _profileDoc!.get().timeout(const Duration(seconds: 10));
      final data = doc.data()?['photo'];
      photoBytes = data is String ? base64Decode(data) : null;
    } catch (e) {
      debugPrint('Gagal memuat foto profil: $e');
    }
    notifyListeners();
  }

  /// Kosongkan profil saat keluar.
  void clear() {
    uid = null;
    name = 'User';
    email = '';
    photoUrl = null;
    photoBytes = null;
    notifyListeners();
  }

  void setName(String newName) {
    name = newName;
    notifyListeners();
  }

  /// Simpan foto profil. Mengembalikan false jika file terlalu besar.
  Future<bool> setPhoto(String path) async {
    try {
      final bytes = await XFile(path).readAsBytes();
      if (bytes.length > 650000) return false; // batas dokumen Firestore 1 MiB
      photoBytes = bytes;
      notifyListeners();
      _profileDoc
          ?.set({'photo': base64Encode(bytes)}, SetOptions(merge: true))
          .catchError((Object e) => debugPrint('Gagal simpan foto profil: $e'));
      return true;
    } catch (e) {
      debugPrint('Gagal membaca foto profil: $e');
      return false;
    }
  }
}

/// Satu objek yang dipakai bersama oleh seluruh aplikasi.
final profileStore = ProfileStore();