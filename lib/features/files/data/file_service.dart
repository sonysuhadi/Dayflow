
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cross_file/cross_file.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:mime/mime.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DayFlowFile {
  final String id;
  final String name;
  final String path;
  final int size;
  final String? mimeType;
  final DateTime createdAt;

  const DayFlowFile({
    required this.id,
    required this.name,
    required this.path,
    required this.size,
    required this.mimeType,
    required this.createdAt,
  });

  factory DayFlowFile.fromMap(
    String id,
    Map<String, dynamic> map,
  ) {
    final timestamp = map['createdAt'];

    return DayFlowFile(
      id: id,
      name: map['name'] as String? ?? 'Untitled',
      path: map['path'] as String? ?? '',
      size: (map['size'] as num?)?.toInt() ?? 0,
      mimeType: map['mimeType'] as String?,
      createdAt: timestamp is Timestamp
          ? timestamp.toDate()
          : DateTime.now(),
    );
  }
}

class FileService {
  FileService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    SupabaseClient? supabase,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _supabase = supabase ?? Supabase.instance.client;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final SupabaseClient _supabase;

  static const String bucketName = 'dayflow-files';

  // UID pengguna Firebase yang sedang login.
  String get _uid {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Kamu harus login terlebih dahulu.');
    }

    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _filesCollection {
    return _firestore
        .collection('users')
        .doc(_uid)
        .collection('files');
  }

  // Memeriksa Firebase Authentication dan custom claims.
  Future<void> checkFirebaseToken() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Kamu harus login terlebih dahulu.');
    }

    try {
      // Paksa refresh agar menggunakan token terbaru.
      final tokenResult = await user.getIdTokenResult(true);
      final claims = tokenResult.claims ?? {};

      debugPrint('========== DAYFLOW AUTH CHECK ==========');
      debugPrint('Firebase UID: ${user.uid}');
      debugPrint('Firebase email: ${user.email}');
      debugPrint('Firebase claims: $claims');
      debugPrint('Firebase role: ${claims['role']}');
      debugPrint('========================================');

      if (claims['role'] != 'authenticated') {
        throw Exception(
          'Custom claim role: authenticated belum terbaca. '
          'Role sekarang: ${claims['role']}. '
          'Pastikan Firebase custom claims sudah diatur '
          'dan coba login ulang.',
        );
      }

      // Pastikan token dapat diambil.
      final token = await user.getIdToken();

      if (token == null || token.isEmpty) {
        throw Exception('Firebase ID Token tidak tersedia.');
      }
    } catch (e) {
      debugPrint('Firebase token check error: $e');
      rethrow;
    }
  }

  // Mengambil semua file.
  Future<List<DayFlowFile>> getFiles() async {
    final snapshot = await _filesCollection
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => DayFlowFile.fromMap(doc.id, doc.data()))
        .toList();
  }

  // Memantau perubahan file.
  Stream<List<DayFlowFile>> watchFiles() {
    return _filesCollection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => DayFlowFile.fromMap(
                  doc.id,
                  doc.data(),
                ),
              )
              .toList(),
        );
  }

  // Upload file ke Supabase Storage.
  Future<DayFlowFile> uploadFile(XFile file) async {
    final uid = _uid;

    // Periksa token sebelum upload.
    await checkFirebaseToken();

    final bytes = await file.readAsBytes();

    if (bytes.isEmpty) {
      throw Exception('File kosong atau tidak dapat dibaca.');
    }

    final fileId = _filesCollection.doc().id;

    final safeName = file.name.replaceAll(
      RegExp(r'[^a-zA-Z0-9._-]'),
      '_',
    );

    final storagePath = '${uid}/${fileId}_$safeName';

    final detectedMime =
        lookupMimeType(file.name, headerBytes: bytes) ??
            'application/octet-stream';

    var uploaded = false;

    try {
      debugPrint('========== DAYFLOW FILE UPLOAD ==========');
      debugPrint('UID: $uid');
      debugPrint('File: ${file.name}');
      debugPrint('Path: $storagePath');
      debugPrint('Size: ${bytes.length}');
      debugPrint('=========================================');

      // Upload ke Supabase.
      await _supabase.storage.from(bucketName).uploadBinary(
            storagePath,
            Uint8List.fromList(bytes),
            fileOptions: FileOptions(
              contentType: detectedMime,
              upsert: false,
            ),
          );

      uploaded = true;

      final now = FieldValue.serverTimestamp();

      final metadata = <String, dynamic>{
        'name': file.name,
        'path': storagePath,
        'size': bytes.length,
        'mimeType': detectedMime,
        'createdAt': now,
        'updatedAt': now,
      };

      // Simpan metadata ke Firestore.
      await _filesCollection.doc(fileId).set(metadata);

      debugPrint('Upload berhasil: $storagePath');

      return DayFlowFile(
        id: fileId,
        name: file.name,
        path: storagePath,
        size: bytes.length,
        mimeType: detectedMime,
        createdAt: DateTime.now(),
      );
    } catch (e) {
      debugPrint('Upload error: $e');

      // Hapus file dari Storage jika penyimpanan metadata gagal.
      if (uploaded) {
        try {
          await _supabase.storage
              .from(bucketName)
              .remove([storagePath]);
        } catch (rollbackError) {
          debugPrint('Rollback error: $rollbackError');
        }
      }

      throw Exception('Upload gagal: $e');
    }
  }

  // Membuat signed URL untuk download.
  Future<String> getDownloadUrl(DayFlowFile file) async {
    if (file.path.isEmpty) {
      throw Exception('Lokasi file tidak ditemukan.');
    }

    await checkFirebaseToken();

    return _supabase.storage
        .from(bucketName)
        .createSignedUrl(file.path, 60);
  }

  // Menghapus file dari Storage dan Firestore.
  Future<void> deleteFile(DayFlowFile file) async {
    await checkFirebaseToken();

    if (file.path.isNotEmpty) {
      await _supabase.storage
          .from(bucketName)
          .remove([file.path]);
    }

    await _filesCollection.doc(file.id).delete();
  }

  // Format ukuran file.
  static String formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';

    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }

    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  // Format tanggal.
  static String formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  // Icon berdasarkan ekstensi file.
  static IconData fileIcon(String name) {
    final extension = name.split('.').last.toLowerCase();

    switch (extension) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'doc':
      case 'docx':
      case 'txt':
        return Icons.description_outlined;
      case 'xls':
      case 'xlsx':
      case 'csv':
        return Icons.table_chart;
      case 'png':
      case 'jpg':
      case 'jpeg':
      case 'gif':
      case 'webp':
        return Icons.image_outlined;
      case 'zip':
      case 'rar':
      case '7z':
        return Icons.folder_zip_outlined;
      case 'mp4':
      case 'mov':
      case 'avi':
        return Icons.video_file_outlined;
      default:
        return Icons.insert_drive_file_outlined;
    }
  }

  // Warna berdasarkan ekstensi file.
  static Color fileColor(String name) {
    final extension = name.split('.').last.toLowerCase();

    switch (extension) {
      case 'pdf':
        return Colors.red;
      case 'doc':
      case 'docx':
      case 'txt':
        return Colors.blue;
      case 'xls':
      case 'xlsx':
      case 'csv':
        return Colors.green;
      case 'png':
      case 'jpg':
      case 'jpeg':
      case 'gif':
      case 'webp':
        return Colors.purple;
      case 'zip':
      case 'rar':
      case '7z':
        return Colors.orange;
      default:
        return Colors.blueGrey;
    }
  }
}
