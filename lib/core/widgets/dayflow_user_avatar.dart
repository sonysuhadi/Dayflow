import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../features/chat/data/public_profile_service.dart';
import '../theme/dayflow_theme.dart';

/// Avatar pengguna yang dipakai di semua header.
///
/// Sumber foto berurutan: avatar Supabase (`publicProfiles.avatarPath`),
/// foto publik (`photoUrl`), lalu foto akun Firebase. Kalau tidak ada,
/// ditampilkan huruf awal nama.
class DayFlowUserAvatar extends StatelessWidget {
  const DayFlowUserAvatar({
    super.key,
    this.radius = 18,
    this.background = Colors.white,
    this.foreground = DayFlowColors.primary,
  });

  final double radius;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final letter = _letterFor(user);

    if (user == null) {
      return _buildContent(letter, '');
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('publicProfiles')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() ?? const <String, dynamic>{};

        final path = data['avatarPath']?.toString() ?? '';
        final supabaseUrl = PublicProfileService.avatarPublicUrl(path);

        final version = data['updatedAt'];
        final cacheBust = supabaseUrl != null && version is Timestamp
            ? '?v=${version.millisecondsSinceEpoch}'
            : '';

        final storedPhoto = data['photoUrl']?.toString().trim() ?? '';
        final authPhoto = user.photoURL?.trim() ?? '';

        final photo = supabaseUrl != null && supabaseUrl.isNotEmpty
            ? '$supabaseUrl$cacheBust'
            : storedPhoto.isNotEmpty
                ? storedPhoto
                : authPhoto;

        return _buildContent(letter, photo);
      },
    );
  }

  Widget _buildContent(String letter, String photo) {
    final size = radius * 2;

    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: photo.isEmpty
            ? _letterAvatar(letter, size)
            : Image.network(
                photo,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _letterAvatar(letter, size),
              ),
      ),
    );
  }

  Widget _letterAvatar(String letter, double size) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: background,
      child: Text(
        letter,
        style: TextStyle(
          color: foreground,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.4,
        ),
      ),
    );
  }

  String _letterFor(User? user) {
    final name = user?.displayName?.trim();

    if (name != null && name.isNotEmpty) {
      return name.characters.first.toUpperCase();
    }

    final email = user?.email?.trim();

    if (email != null && email.isNotEmpty) {
      return email.characters.first.toUpperCase();
    }

    return 'D';
  }
}
