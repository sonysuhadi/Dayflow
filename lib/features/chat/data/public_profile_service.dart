import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';

class PublicProfileService {
  static final _db = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;
  static final _storage = Supabase.instance.client.storage;

  static const String _bucket = 'dayflow-files';

  static String normalizePhone(String phone) {
    var result = phone.replaceAll(RegExp(r'[\s\-()]'), '');

    if (result.startsWith('08')) {
      result = '+62${result.substring(1)}';
    } else if (result.startsWith('62')) {
      result = '+$result';
    } else if (result.startsWith('8')) {
      result = '+62$result';
    }

    return result;
  }

  static Future<void> syncProfile() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final email = user.email?.trim().toLowerCase();
    if (email == null || email.isEmpty) return;

    final ref = _db.collection('publicProfiles').doc(user.uid);
    final snapshot = await ref.get();

    final data = <String, dynamic>{
      'uid': user.uid,
      'name': user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : email.split('@').first,
      'email': email,
      'photoUrl': user.photoURL ?? '',
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (!snapshot.exists) {
      data['createdAt'] = FieldValue.serverTimestamp();
    }

    await ref.set(data, SetOptions(merge: true));
  }

  static Future<void> updateProfile({
    required String name,
    String? username,
    String? phoneNumber,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Kamu belum login.');

    final cleanName = name.trim();
    final cleanUsername = username?.trim().replaceFirst('@', '').toLowerCase();

    final cleanPhone = phoneNumber == null || phoneNumber.trim().isEmpty
        ? null
        : normalizePhone(phoneNumber);

    if (cleanName.isEmpty) {
      throw Exception('Nama tidak boleh kosong.');
    }

    if (cleanUsername != null &&
        !RegExp(r'^[a-z0-9_]{3,30}$').hasMatch(cleanUsername)) {
      throw Exception('Username harus 3–30 karakter, huruf, angka, atau _.');
    }

    await _db.collection('publicProfiles').doc(user.uid).set({
      'name': cleanName,
      if (cleanUsername != null) ...{
        'username': cleanUsername,
        'usernameLower': cleanUsername,
      },
      if (cleanPhone != null) 'phoneNumber': cleanPhone,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await user.updateDisplayName(cleanName);

    await _db.collection('users').doc(user.uid).set({
      'displayName': cleanName,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Future<void> updateAvatarFromGallery() async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Kamu belum login.');

    final picker = ImagePicker();

    final image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1024,
    );

    if (image == null) return;

    final bytes = await image.readAsBytes();
    final extension = image.name.split('.').last.toLowerCase();

    final safeExtension =
        ['jpg', 'jpeg', 'png', 'webp'].contains(extension) ? extension : 'jpg';

    final contentType = switch (safeExtension) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };

    final path = '${user.uid}/avatars/profile.$safeExtension';

    await _storage.from(_bucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            upsert: true,
            contentType: contentType,
          ),
        );

    await _db.collection('publicProfiles').doc(user.uid).set({
      'avatarPath': path,
      'photoUrl': '',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    debugPrint('AVATAR UPLOADED: $path');
  }

  static String? avatarPublicUrl(String path) {
    try {
      final cleanPath = path.trim().replaceAll('\\', '/');

      if (cleanPath.isEmpty) return null;

      return _storage.from(_bucket).getPublicUrl(cleanPath);
    } catch (error) {
      debugPrint('GET AVATAR URL ERROR: $error');
      return null;
    }
  }

  static Future<String?> getAvatarUrl(String path) async {
    final url = avatarPublicUrl(path);
    debugPrint('AVATAR URL: $url');
    return url;
  }
}
