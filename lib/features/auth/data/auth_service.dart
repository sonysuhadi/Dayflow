import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../files/data/supabase_test.dart';
import '../../chat/data/public_profile_service.dart';

class AuthService {
  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    GoogleSignIn? googleSignIn,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _googleSignIn = googleSignIn;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn? _googleSignIn;

  User? get currentUser => _auth.currentUser;

  Future<UserCredential?> signInWithGoogle() async {
    late UserCredential userCredential;

    if (kIsWeb) {
      final provider = GoogleAuthProvider()
        ..addScope('email')
        ..setCustomParameters({
          'prompt': 'select_account',
        });

      userCredential = await _auth.signInWithPopup(provider);
    } else {
      final googleSignIn = _googleSignIn ?? GoogleSignIn();
      final account = await googleSignIn.signIn();

      if (account == null) return null;

      final googleAuth = await account.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      userCredential = await _auth.signInWithCredential(credential);
    }

    final user = userCredential.user;

    if (user != null) {
      // Function menetapkan custom claim role=authenticated untuk Supabase.
      // Harus dipanggil setelah Firebase login berhasil.
      try {
        final callable =
            FirebaseFunctions.instance.httpsCallable('enableSupabaseStorage');
        await callable.call();
        await user.getIdToken(true);
      } on FirebaseFunctionsException catch (error) {
        debugPrint(
          'Gagal mengaktifkan Supabase role: ${error.code} ${error.message}',
        );
      }

      final tokenResult = await user.getIdTokenResult();
      debugPrint('Custom Claims: ${tokenResult.claims}');

      final userRef = _firestore.collection('users').doc(user.uid);

      final userData = <String, dynamic>{
        'uid': user.uid,
        'displayName': user.displayName ?? 'Pengguna DayFlow',
        'email': user.email,
        'photoURL': user.photoURL,
        'provider': 'google',
        'updatedAt': FieldValue.serverTimestamp(),
        'lastLoginAt': FieldValue.serverTimestamp(),
      };

      if (userCredential.additionalUserInfo?.isNewUser ?? false) {
        userData['createdAt'] = FieldValue.serverTimestamp();
      }

      await userRef.set(userData, SetOptions(merge: true));

      // Sinkronkan profil publik terlebih dahulu.
      await PublicProfileService.syncProfile();

      // Tes Supabase setelah profil berhasil disimpan.
      try {
        await SupabaseTest.checkConnection();
      } catch (e) {
        debugPrint('Supabase connection error: $e');
      }
    }

    return userCredential;
  }

  Future<void> signOut() async {
    // Firebase dulu; kalau sudah signOut, jangan biarkan GoogleSignIn error
    // memblokir navigasi ke halaman login.
    await _auth.signOut();

    if (!kIsWeb) {
      try {
        final googleSignIn = _googleSignIn ?? GoogleSignIn();
        await googleSignIn.signOut();
      } catch (e) {
        debugPrint('GoogleSignIn signOut error: $e');
      }
    }
  }

  Future<void> updateDisplayName(String name) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('Pengguna belum login.');
    }

    final trimmedName = name.trim();

    await user.updateDisplayName(trimmedName);

    await _firestore.collection('users').doc(user.uid).set({
      'displayName': trimmedName,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await user.reload();

    // Perbarui juga profil publik.
    await PublicProfileService.syncProfile();
  }
}
