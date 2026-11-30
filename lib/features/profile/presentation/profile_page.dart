
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/data/auth_service.dart';
import '../../chat/data/public_profile_service.dart';

// ======================================================
// DAYFLOW PROFILE COLORS
// ======================================================

const Color _primary = Color(0xFF2563EB);
const Color _purple = Color(0xFF7C3AED);

Color _profileSurface(BuildContext context) {
  return Theme.of(context).colorScheme.surface;
}

Color _profileBackground(BuildContext context) {
  return Theme.of(context).scaffoldBackgroundColor;
}

Color _profileMuted(BuildContext context) {
  return Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55);
}

Color _profileBorder(BuildContext context) {
  return Theme.of(context).dividerColor.withValues(alpha: 0.15);
}

// ======================================================
// PROFILE PAGE
// ======================================================

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _phoneController = TextEditingController();

  bool _loading = true;
  bool _saving = false;

  String? _avatarPath;
  String? _avatarUrl;

  User? get _user => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  // ======================================================
  // LOAD PROFILE
  // ======================================================

  Future<void> _loadProfile() async {
    final user = _user;

    if (user == null) {
      if (mounted) {
        setState(() => _loading = false);
      }
      return;
    }

    try {
      await PublicProfileService.syncProfile();

      final doc = await FirebaseFirestore.instance
          .collection('publicProfiles')
          .doc(user.uid)
          .get();

      final data = doc.data() ?? {};

      _nameController.text =
          (data['name'] ?? user.displayName ?? '').toString();

      _usernameController.text =
          (data['username'] ?? '').toString();

      _phoneController.text =
          (data['phoneNumber'] ?? '').toString();

      _avatarPath = data['avatarPath']?.toString();

      if (_avatarPath != null && _avatarPath!.isNotEmpty) {
        _avatarUrl = await PublicProfileService.getAvatarUrl(_avatarPath!);
      }
    } catch (e) {
      _showMessage('Gagal memuat profil: $e');
    }

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  // ======================================================
  // CHANGE PHOTO
  // ======================================================

  Future<void> _changePhoto() async {
    if (_saving) return;

    try {
      setState(() => _saving = true);

      await PublicProfileService.updateAvatarFromGallery();

      final user = _user;
      if (user == null) return;

      final doc = await FirebaseFirestore.instance
          .collection('publicProfiles')
          .doc(user.uid)
          .get();

      final path = doc.data()?['avatarPath']?.toString();

      if (path != null && path.isNotEmpty) {
        final url = await PublicProfileService.getAvatarUrl(path);

        if (mounted) {
          setState(() {
            _avatarPath = path;
            _avatarUrl = url;
          });
        }
      }

      _showMessage('Foto profil berhasil diperbarui.');
    } catch (e) {
      _showMessage('Gagal mengganti foto: $e');
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  // ======================================================
  // SAVE PROFILE
  // ======================================================

  Future<void> _saveProfile() async {
    if (_saving) return;

    try {
      setState(() => _saving = true);

      await PublicProfileService.updateProfile(
        name: _nameController.text.trim(),
        username: _usernameController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
      );

      if (mounted) {
        FocusScope.of(context).unfocus();
        _showMessage('Profil berhasil diperbarui.');
      }
    } catch (e) {
      _showMessage('Gagal menyimpan profil: $e');
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  // ======================================================
  // SIGN OUT
  // ======================================================

  Future<void> _signOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Keluar dari DayFlow?',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: const Text(
            'Kamu perlu login kembali untuk mengakses akun.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      try {
        await AuthService().signOut();

        if (mounted) {
          Navigator.pop(context);
        }
      } catch (e) {
        _showMessage('Gagal keluar: $e');
      }
    }
  }

  // ======================================================
  // MESSAGE
  // ======================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ======================================================
  // SECTION TITLE
  // ======================================================

  Widget _sectionTitle(String title, {String? subtitle}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: _profileMuted(context),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ======================================================
  // PROFILE AVATAR
  // ======================================================

  Widget _buildAvatar() {
    final name = _nameController.text.trim();
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'D';

    ImageProvider? imageProvider;

    if (_avatarUrl != null && _avatarUrl!.isNotEmpty) {
      imageProvider = NetworkImage(_avatarUrl!);
    } else if (_user?.photoURL != null &&
        _user!.photoURL!.isNotEmpty) {
      imageProvider = NetworkImage(_user!.photoURL!);
    }

    return Stack(
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: _primary.withValues(alpha: 0.25),
              width: 2,
            ),
          ),
          child: CircleAvatar(
            radius: 49,
            backgroundColor: const Color(0xFFDBEAFE),
            backgroundImage: imageProvider,
            onBackgroundImageError: imageProvider == null
                ? null
                : (error, stackTrace) {
                    debugPrint('PROFILE AVATAR ERROR: $error');
                  },
            child: imageProvider == null
                ? Text(
                    initial,
                    style: const TextStyle(
                      fontSize: 34,
                      color: _primary,
                      fontWeight: FontWeight.w800,
                    ),
                  )
                : null,
          ),
        ),
        Positioned(
          right: 1,
          bottom: 1,
          child: Material(
            color: _primary,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: _saving ? null : _changePhoto,
              customBorder: const CircleBorder(),
              child: const Padding(
                padding: EdgeInsets.all(10),
                child: Icon(
                  Icons.camera_alt_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ======================================================
  // PROFILE HEADER
  // ======================================================

  Widget _profileHeader() {
    final user = _user;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: _profileSurface(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _profileBorder(context)),
      ),
      child: Column(
        children: [
          _buildAvatar(),
          const SizedBox(height: 15),
          Text(
            _nameController.text.trim().isEmpty
                ? 'Pengguna DayFlow'
                : _nameController.text.trim(),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            user?.email ?? '-',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: _profileMuted(context),
            ),
          ),
          const SizedBox(height: 13),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: _primary.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.verified_rounded,
                  color: _primary,
                  size: 15,
                ),
                SizedBox(width: 6),
                Text(
                  'Akun DayFlow',
                  style: TextStyle(
                    color: _primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Ketuk ikon kamera untuk mengganti foto profil',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: _profileMuted(context),
            ),
          ),
        ],
      ),
    );
  }

  // ======================================================
  // INPUT FIELD
  // ======================================================

  Widget _profileField({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    bool readOnly = false,
    ValueChanged<String>? onChanged,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      readOnly: readOnly,
      onChanged: onChanged,
      style: TextStyle(
        fontSize: 13,
        color: readOnly ? _profileMuted(context) : null,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(
          icon,
          size: 20,
          color: readOnly ? _profileMuted(context) : _primary,
        ),
        filled: true,
        fillColor: readOnly
            ? _profileBackground(context)
            : _profileSurface(context),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: _profileBorder(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: _profileBorder(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: _primary,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  // ======================================================
  // SAVE BUTTON
  // ======================================================

  Widget _saveButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: FilledButton.icon(
        onPressed: _saving ? null : _saveProfile,
        style: FilledButton.styleFrom(
          backgroundColor: _primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _primary.withValues(alpha: 0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: _saving
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.save_outlined, size: 19),
        label: Text(
          _saving ? 'Menyimpan...' : 'Simpan Perubahan',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  // ======================================================
  // ACCOUNT INFORMATION
  // ======================================================

  Widget _accountInfoCard({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _profileSurface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _profileBorder(context)),
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              icon,
              color: color,
              size: 21,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: _profileMuted(context),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.check_circle_rounded,
            color: Colors.green.shade600,
            size: 19,
          ),
        ],
      ),
    );
  }

  // ======================================================
  // SIGN OUT BUTTON
  // ======================================================

  Widget _signOutButton() {
    return InkWell(
      onTap: _signOut,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: Colors.red.withValues(alpha: 0.15),
          ),
        ),
        child: const Row(
          children: [
            Icon(
              Icons.logout_rounded,
              color: Colors.red,
              size: 21,
            ),
            SizedBox(width: 13),
            Expanded(
              child: Text(
                'Sign Out',
                style: TextStyle(
                  color: Colors.red,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.red,
            ),
          ],
        ),
      ),
    );
  }

  // ======================================================
  // BUILD
  // ======================================================

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: _profileBackground(context),
        body: const Center(
          child: CircularProgressIndicator(
            color: _primary,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _profileBackground(context),
      appBar: AppBar(
        title: const Text(
          'My Profile',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        backgroundColor: _profileBackground(context),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
        children: [
          // PROFILE HEADER
          _profileHeader(),

          const SizedBox(height: 26),

          // PROFILE FORM
          _sectionTitle(
            'Informasi Profil',
            subtitle: 'Kelola informasi akun DayFlow kamu.',
          ),

          _profileField(
            label: 'Nama lengkap',
            hint: 'Masukkan nama lengkap',
            icon: Icons.person_outline_rounded,
            controller: _nameController,
            onChanged: (_) => setState(() {}),
          ),

          const SizedBox(height: 14),

          _profileField(
            label: 'Username',
            hint: 'contoh: sony_suhadi',
            icon: Icons.alternate_email_rounded,
            controller: _usernameController,
          ),

          const SizedBox(height: 14),

          _profileField(
            label: 'Nomor HP',
            hint: '08xxxxxxxxxx',
            icon: Icons.phone_outlined,
            controller: _phoneController,
            keyboardType: TextInputType.phone,
          ),

          const SizedBox(height: 14),

          _profileField(
            label: 'Email Google',
            hint: '',
            icon: Icons.email_outlined,
            controller: TextEditingController(
              text: _user?.email ?? '-',
            ),
            readOnly: true,
          ),

          const SizedBox(height: 20),

          _saveButton(),

          const SizedBox(height: 28),

          // ACCOUNT INFORMATION
          _sectionTitle(
            'Informasi Akun',
            subtitle: 'Layanan yang digunakan oleh akun kamu.',
          ),

          _accountInfoCard(
            icon: Icons.verified_user_outlined,
            color: _primary,
            title: 'Firebase Authentication',
            subtitle: 'Login dan autentikasi akun',
          ),

          const SizedBox(height: 11),

          _accountInfoCard(
            icon: Icons.cloud_done_outlined,
            color: Colors.green,
            title: 'Cloud Firestore',
            subtitle: 'Penyimpanan informasi profil',
          ),

          const SizedBox(height: 28),

          // ACCOUNT ACTIONS
          _sectionTitle('Account Actions'),

          _signOutButton(),

          const SizedBox(height: 25),

          Center(
            child: Text(
              'DayFlow • Your personal workspace',
              style: TextStyle(
                color: _profileMuted(context),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
