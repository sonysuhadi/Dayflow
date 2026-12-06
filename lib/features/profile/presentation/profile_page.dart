import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../auth/data/auth_service.dart';
import '../../chat/data/public_profile_service.dart';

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
  String? _avatarUrl;

  User? get _user => FirebaseAuth.instance.currentUser;

  Color get _primary => Theme.of(context).colorScheme.primary;
  Color get _surface => Theme.of(context).colorScheme.surface;
  Color get _ink => Theme.of(context).colorScheme.onSurface;
  Color get _muted => Theme.of(context).colorScheme.onSurfaceVariant;
  Color get _border => Theme.of(context).dividerColor.withValues(alpha: .25);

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

  // ============================================================
  // LOAD PROFILE
  // ============================================================

  Future<void> _loadProfile() async {
    final user = _user;

    if (user == null) {
      if (mounted) setState(() => _loading = false);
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

      _usernameController.text = (data['username'] ?? '').toString();

      _phoneController.text = (data['phoneNumber'] ?? '').toString();

      final avatarPath = data['avatarPath']?.toString();

      if (avatarPath != null && avatarPath.isNotEmpty) {
        _avatarUrl = await PublicProfileService.getAvatarUrl(avatarPath);
      } else {
        _avatarUrl = null;
      }
    } catch (e) {
      debugPrint('PROFILE LOAD ERROR: $e');
      _message('Profil belum dapat dimuat. Coba lagi.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ============================================================
  // OPEN MY PROFILE
  // ============================================================

  Future<void> _openMyProfile() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => _MyProfilePage(
          nameController: _nameController,
          usernameController: _usernameController,
          phoneController: _phoneController,
          initialAvatarUrl: _avatarUrl,
        ),
      ),
    );

    if (!mounted) return;

    // Refresh profile after returning from the editor.
    await _loadProfile();
  }

  // ============================================================
  // SIGN OUT
  // ============================================================

  Future<void> _signOut() async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final scheme = theme.colorScheme;
        final screenHeight = MediaQuery.of(sheetContext).size.height;

        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: screenHeight * .85,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: scheme.onSurface.withValues(alpha: .15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDC2626).withValues(alpha: .09),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.logout_rounded,
                        color: Color(0xFFDC2626),
                        size: 25,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Keluar dari DayFlow?',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.4,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      'Kamu akan keluar dari akun ini. '
                      'Masuk kembali kapan saja untuk melanjutkan '
                      'aktivitasmu di DayFlow.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 23),
                    SizedBox(
                      width: double.infinity,
                      height: 49,
                      child: FilledButton(
                        onPressed: () {
                          Navigator.pop(sheetContext, true);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFDC2626),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: const Text(
                          'Ya, keluar dari akun',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    SizedBox(
                      width: double.infinity,
                      height: 47,
                      child: TextButton(
                        onPressed: () {
                          Navigator.pop(sheetContext, false);
                        },
                        child: const Text(
                          'Batalkan',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await AuthService().signOut();

      if (!mounted) return;

      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      debugPrint('SIGN OUT ERROR: $e');
      _message('Gagal keluar dari akun.');
    }
  }

  // ============================================================
  // SNACKBAR
  // ============================================================

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  // ============================================================
  // INFORMATION NAVIGATION
  // ============================================================

  void _showInfo({
    required String title,
    required String message,
    required IconData icon,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _ProfileInformationPage(
          title: title,
          message: message,
          icon: icon,
        ),
      ),
    );
  }

  // ============================================================
  // ACCOUNT DETAILS
  // ============================================================

  void _showAccountDetails() {
    final user = _user;
    if (user == null) return;

    final provider = user.providerData.isNotEmpty
        ? user.providerData.map((e) {
            switch (e.providerId) {
              case 'google.com':
                return 'Google';
              case 'password':
                return 'Email';
              case 'phone':
                return 'Nomor telepon';
              default:
                return 'Akun terhubung';
            }
          }).join(', ')
        : 'Tidak diketahui';

    final createdAt = user.metadata.creationTime;

    _showInfo(
      title: 'Detail akun',
      icon: Icons.manage_accounts_outlined,
      message: [
        '## Email',
        user.email ?? '-',
        '## Metode masuk',
        provider,
        '## Status email',
        user.emailVerified ? 'Terverifikasi' : 'Belum diverifikasi',
        '## Akun dibuat',
        createdAt == null ? '-' : _formatDate(createdAt),
      ].join('\n\n'),
    );
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();

    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }

  // ============================================================
  // SECURITY
  // ============================================================

  void _showSecurity() {
    _showInfo(
      title: 'Keamanan akun',
      icon: Icons.shield_outlined,
      message: [
        '## Jaga keamanan akun',
        'Pastikan akun yang kamu gunakan hanya dapat diakses oleh dirimu sendiri.',
        '## Akun Google',
        'Jika masuk menggunakan Google, pengaturan keamanan akun dilakukan melalui akun Google yang terhubung.',
        '## Perangkat bersama',
        'Jika menggunakan perangkat milik orang lain, jangan lupa keluar dari akun setelah selesai.',
        '## Lindungi informasi pribadi',
        'Jangan membagikan kode verifikasi, kata sandi, atau informasi pribadi kepada orang lain.',
      ].join('\n\n'),
    );
  }

  // ============================================================
  // PRIVACY POLICY
  // ============================================================

  void _showPrivacyPolicy() {
    _showInfo(
      title: 'Kebijakan Privasi',
      icon: Icons.privacy_tip_outlined,
      message: [
        '## Privasi kamu penting',
        'DayFlow menghargai privasi setiap pengguna. Kebijakan ini menjelaskan informasi yang dapat diproses ketika kamu menggunakan aplikasi.',
        '## Informasi akun',
        'Informasi yang dapat diproses meliputi nama, alamat email, username, nomor telepon, dan foto profil yang kamu tambahkan.',
        '## Aktivitas dan konten',
        'Informasi tugas, jadwal, pesan, file, serta aktivitas workspace diproses agar fitur DayFlow dapat berjalan.',
        '## Berbagi informasi',
        'Konten yang kamu bagikan ke workspace atau percakapan dapat dilihat oleh anggota yang memiliki akses ke ruang tersebut. Periksa kembali sebelum membagikan konten.',
        '## Penggunaan informasi',
        'Informasi digunakan untuk menyediakan fitur, menampilkan profil, menyinkronkan aktivitas, dan mengelola kolaborasi.',
        '## Keamanan informasi',
        'DayFlow menerapkan pengaturan akses untuk membantu melindungi informasi pengguna. Kamu juga perlu menjaga keamanan akun dan tidak membagikan informasi rahasia.',
        '## Permintaan pengguna',
        'Kamu dapat memperbarui informasi profil melalui halaman Profil Saya. Untuk permintaan koreksi atau penghapusan data, hubungi pengelola DayFlow melalui kanal resmi.',
        '## Perubahan kebijakan',
        'Kebijakan ini dapat diperbarui jika terdapat perubahan fitur atau cara pengelolaan informasi.',
      ].join('\n\n'),
    );
  }

  // ============================================================
  // TERMS
  // ============================================================

  void _showTerms() {
    _showInfo(
      title: 'Syarat & Ketentuan',
      icon: Icons.description_outlined,
      message: [
        '## 1. Penggunaan aplikasi',
        'Dengan menggunakan DayFlow, kamu setuju untuk menggunakan aplikasi secara bertanggung jawab dan mematuhi ketentuan yang berlaku.',
        '## 2. Akun pengguna',
        'Kamu bertanggung jawab menjaga keamanan akun dan memastikan informasi profil yang diberikan sesuai.',
        '## 3. Konten dan file',
        'Kamu bertanggung jawab atas tugas, pesan, dokumen, gambar, dan konten lain yang diunggah. Jangan mengunggah materi yang melanggar hukum atau hak orang lain.',
        '## 4. Workspace',
        'Konten yang dibagikan dalam workspace dapat dilihat oleh anggota sesuai akses yang diberikan.',
        '## 5. Penggunaan yang dilarang',
        'Dilarang menggunakan DayFlow untuk menyebarkan spam, malware, mengganggu layanan, atau mengakses data pengguna lain tanpa izin.',
        '## 6. Ketersediaan layanan',
        'Beberapa fitur memerlukan koneksi internet. Gangguan jaringan dapat memengaruhi akses dan sinkronisasi informasi.',
        '## 7. Perubahan ketentuan',
        'Ketentuan dapat diperbarui seiring perkembangan aplikasi.',
      ].join('\n\n'),
    );
  }

  // ============================================================
  // SUPPORT
  // ============================================================

  void _showSupport() {
    _showInfo(
      title: 'Bantuan & dukungan',
      icon: Icons.support_agent_outlined,
      message: [
        '## Tidak dapat masuk',
        'Pastikan koneksi internet aktif dan gunakan akun yang sama dengan akun yang sebelumnya kamu gunakan di DayFlow.',
        '## Foto profil tidak berubah',
        'Pastikan foto berhasil dipilih dan tunggu sampai proses pembaruan selesai.',
        '## File tidak dapat dibuka',
        'Periksa koneksi internet dan pastikan kamu memiliki akses ke workspace tempat file tersebut dibagikan.',
        '## Pesan belum muncul',
        'Tunggu proses sinkronisasi selesai. Jika belum muncul, coba buka kembali halaman percakapan.',
        '## Melaporkan masalah',
        'Saat menghubungi pengelola DayFlow, sertakan nama fitur, langkah yang dilakukan, dan screenshot jika tersedia.',
        '## Keamanan informasi',
        'Jangan pernah mengirim kata sandi atau kode verifikasi saat melaporkan masalah.',
      ].join('\n\n'),
    );
  }

  // ============================================================
  // ABOUT DAYFLOW
  // ============================================================

  void _showAbout() {
    _showInfo(
      title: 'Tentang DayFlow',
      icon: Icons.info_outline_rounded,
      message: [
        '## DayFlow',
        'DayFlow merupakan aplikasi produktivitas digital yang membantu pengguna mengelola aktivitas dan pekerjaan sehari-hari dengan lebih teratur. Aplikasi ini dirancang untuk mahasiswa, pelajar, maupun pekerja yang membutuhkan ruang terpadu untuk mengatur tugas, menyusun jadwal, menyimpan file, dan berkomunikasi dalam satu tempat.',
        'Melalui DayFlow, pengguna dapat mengelola aktivitas secara pribadi maupun bekerja sama dengan orang lain melalui fitur workspace. Pengguna dapat membuat ruang kerja bersama, mengundang anggota menggunakan kode atau tautan undangan, serta berbagi file dan informasi sesuai kebutuhan.',
        'DayFlow juga menyediakan fitur komunikasi yang memungkinkan pengguna bertukar pesan secara pribadi maupun dalam grup sehingga koordinasi pekerjaan dan kegiatan bersama menjadi lebih mudah.',
        '## Fitur Utama',
        '1. Manajemen Tugas dan Jadwal\nMembantu pengguna mengatur pekerjaan, mencatat tugas, dan menyusun jadwal aktivitas agar lebih terorganisir.\n\n'
            '2. Personal Workspace\nMenyediakan ruang kerja pribadi untuk mengelola aktivitas dan file milik pengguna.\n\n'
            '3. Shared Workspace\nMemungkinkan beberapa pengguna bekerja sama dalam satu ruang kerja dan berbagi informasi sesuai akses anggota.\n\n'
            '4. Manajemen File\nMemudahkan pengguna mengunggah, menyimpan, mengakses, dan berbagi dokumen maupun file dalam workspace.\n\n'
            '5. Personal Chat\nMemungkinkan pengguna berkomunikasi secara pribadi dengan pengguna lain.\n\n'
            '6. Group Chat\nMenyediakan ruang komunikasi bersama untuk mempermudah koordinasi dan diskusi kelompok.\n\n'
            '7. Undangan Anggota\nMemudahkan pengguna mengajak orang lain bergabung ke workspace melalui kode atau tautan undangan.',
        '## Tujuan DayFlow',
        'DayFlow dikembangkan untuk menyederhanakan pengelolaan aktivitas dan kolaborasi. Dengan menggabungkan pengelolaan tugas, workspace, file, dan komunikasi dalam satu aplikasi, pengguna dapat mengurangi kebutuhan berpindah-pindah platform ketika menjalankan aktivitas sehari-hari.',
        '## Plan. Focus. Flow.',
        'DayFlow bukan sekadar aplikasi pencatat tugas, tetapi ruang produktivitas yang menghubungkan pengelolaan aktivitas pribadi dan kolaborasi bersama dalam satu tempat.',
      ].join('\n\n'),
    );
  }

  // ============================================================
  // AVATAR
  // ============================================================

  Widget _buildAvatar({double radius = 36}) {
    final name = _nameController.text.trim();
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'D';

    final photo = _avatarUrl?.isNotEmpty == true ? _avatarUrl : _user?.photoURL;

    return CircleAvatar(
      radius: radius,
      backgroundColor: _primary.withValues(alpha: .10),
      backgroundImage:
          photo != null && photo.isNotEmpty ? NetworkImage(photo) : null,
      child: photo == null || photo.isEmpty
          ? Text(
              initial,
              style: TextStyle(
                color: _primary,
                fontSize: radius * .75,
                fontWeight: FontWeight.w800,
              ),
            )
          : null,
    );
  }

  // ============================================================
  // PROFILE HEADER
  // ============================================================

  Widget _buildProfileHeader() {
    final user = _user;
    final name = _nameController.text.trim();

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          _buildAvatar(radius: 30),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? 'Pengguna DayFlow' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.3,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  user?.email ?? 'Email tidak tersedia',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      user?.emailVerified == true
                          ? Icons.verified_rounded
                          : Icons.account_circle_outlined,
                      size: 13,
                      color: user?.emailVerified == true
                          ? const Color(0xFF16A34A)
                          : _muted,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      user?.emailVerified == true
                          ? 'Email terverifikasi'
                          : 'Akun DayFlow',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: user?.emailVerified == true
                            ? const Color(0xFF16A34A)
                            : _muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.chevron_right_rounded,
            color: _muted,
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================

  Widget _sectionTitle(String title, {String? subtitle}) {
    return Padding(
      padding: const EdgeInsets.only(top: 26, bottom: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: _ink,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: -.2,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: _muted,
                fontSize: 11,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // SETTINGS GROUP
  // ============================================================

  Widget _settingsGroup(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _border),
      ),
      child: Column(children: children),
    );
  }

  // ============================================================
  // SETTINGS TILE
  // ============================================================

  Widget _settingTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? iconColor,
    bool showDivider = true,
  }) {
    final color = iconColor ?? _primary;

    return Column(
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
              child: Row(
                children: [
                  Container(
                    width: 37,
                    height: 37,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: .09),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      icon,
                      color: color,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: _ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: _muted,
                            fontSize: 10.5,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: _muted.withValues(alpha: .7),
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            thickness: 1,
            indent: 63,
            endIndent: 13,
            color: _border,
          ),
      ],
    );
  }

  // ============================================================
  // LOGOUT BUTTON
  // ============================================================

  Widget _buildLogoutButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _signOut,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 51,
          decoration: BoxDecoration(
            color: const Color(0xFFDC2626).withValues(alpha: .055),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFFDC2626).withValues(alpha: .18),
            ),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.logout_rounded,
                color: Color(0xFFDC2626),
                size: 18,
              ),
              SizedBox(width: 9),
              Text(
                'Keluar dari akun',
                style: TextStyle(
                  color: Color(0xFFDC2626),
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // MAIN BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final user = _user;
    final theme = Theme.of(context);

    if (_loading) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: Center(
          child: CircularProgressIndicator(color: _primary),
        ),
      );
    }

    if (user == null) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(title: const Text('Profil')),
        body: const Center(
          child: Text('Kamu belum masuk ke DayFlow.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Profil',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -.4,
          ),
        ),
        backgroundColor: theme.scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 36),
        children: [
          // Clickable profile summary.
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _openMyProfile,
              borderRadius: BorderRadius.circular(18),
              child: _buildProfileHeader(),
            ),
          ),

          _sectionTitle(
            'Akun & keamanan',
            subtitle: 'Kelola informasi dan akses akun kamu.',
          ),

          _settingsGroup([
            _settingTile(
              icon: Icons.manage_accounts_outlined,
              title: 'Detail akun',
              subtitle: 'Email dan informasi akun',
              onTap: _showAccountDetails,
            ),
            _settingTile(
              icon: Icons.shield_outlined,
              title: 'Keamanan akun',
              subtitle: 'Tips menjaga keamanan akun',
              onTap: _showSecurity,
              showDivider: false,
            ),
          ]),

          _sectionTitle(
            'Bantuan & informasi',
            subtitle: 'Panduan dan informasi seputar DayFlow.',
          ),

          _settingsGroup([
            _settingTile(
              icon: Icons.privacy_tip_outlined,
              title: 'Kebijakan Privasi',
              subtitle: 'Cara informasi kamu dikelola',
              onTap: _showPrivacyPolicy,
            ),
            _settingTile(
              icon: Icons.description_outlined,
              title: 'Syarat & Ketentuan',
              subtitle: 'Ketentuan penggunaan DayFlow',
              iconColor: const Color(0xFF0D9488),
              onTap: _showTerms,
            ),
            _settingTile(
              icon: Icons.support_agent_outlined,
              title: 'Bantuan & dukungan',
              subtitle: 'Panduan ketika mengalami kendala',
              iconColor: const Color(0xFFD97706),
              onTap: _showSupport,
            ),
            _settingTile(
              icon: Icons.info_outline_rounded,
              title: 'Tentang DayFlow',
              subtitle: 'Kenali DayFlow lebih lanjut',
              iconColor: const Color(0xFF8B5CF6),
              onTap: _showAbout,
              showDivider: false,
            ),
          ]),

          const SizedBox(height: 27),
          _buildLogoutButton(),
          const SizedBox(height: 19),

          Text(
            'DayFlow',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _muted,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: .5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Plan. Focus. Flow.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _muted.withValues(alpha: .8),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// MY PROFILE PAGE
// ============================================================

class _MyProfilePage extends StatefulWidget {
  const _MyProfilePage({
    required this.nameController,
    required this.usernameController,
    required this.phoneController,
    required this.initialAvatarUrl,
  });

  final TextEditingController nameController;
  final TextEditingController usernameController;
  final TextEditingController phoneController;
  final String? initialAvatarUrl;

  @override
  State<_MyProfilePage> createState() => _MyProfilePageState();
}

class _MyProfilePageState extends State<_MyProfilePage> {
  late String? _avatarUrl = widget.initialAvatarUrl;

  bool _saving = false;

  Color get _primary => Theme.of(context).colorScheme.primary;
  Color get _ink => Theme.of(context).colorScheme.onSurface;
  Color get _muted => Theme.of(context).colorScheme.onSurfaceVariant;
  Color get _border => Theme.of(context).dividerColor.withValues(alpha: .25);

  // ============================================================
  // CHANGE PHOTO
  // ============================================================

  Future<void> _changePhoto() async {
    if (_saving) return;

    setState(() => _saving = true);

    try {
      await PublicProfileService.updateAvatarFromGallery();

      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('User tidak ditemukan.');
      }

      final doc = await FirebaseFirestore.instance
          .collection('publicProfiles')
          .doc(user.uid)
          .get();

      final path = doc.data()?['avatarPath']?.toString();

      if (path == null || path.isEmpty) {
        throw Exception('Avatar path tidak ditemukan.');
      }

      final url = await PublicProfileService.getAvatarUrl(path);

      if (!mounted) return;

      setState(() => _avatarUrl = url);

      _message('Foto profil berhasil diperbarui.');
    } catch (e) {
      debugPrint('PROFILE PHOTO ERROR: $e');
      _message('Gagal mengganti foto profil.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ============================================================
  // SAVE PROFILE
  // ============================================================

  Future<void> _saveProfile() async {
    if (_saving) return;

    final name = widget.nameController.text.trim();

    if (name.isEmpty) {
      _message('Nama lengkap tidak boleh kosong.');
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() => _saving = true);

    try {
      await PublicProfileService.updateProfile(
        name: name,
        username: widget.usernameController.text.trim(),
        phoneNumber: widget.phoneController.text.trim(),
      );

      if (!mounted) return;

      _message('Perubahan profil berhasil disimpan.');

      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('PROFILE SAVE ERROR: $e');
      _message('Gagal menyimpan profil. Silakan coba lagi.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ============================================================
  // SNACKBAR
  // ============================================================

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  // ============================================================
  // AVATAR
  // ============================================================

  Widget _buildAvatar() {
    final name = widget.nameController.text.trim();
    final initial = name.isEmpty ? 'D' : name[0].toUpperCase();

    final photo = _avatarUrl?.isNotEmpty == true
        ? _avatarUrl
        : FirebaseAuth.instance.currentUser?.photoURL;

    return Stack(
      children: [
        CircleAvatar(
          radius: 43,
          backgroundColor: _primary.withValues(alpha: .10),
          backgroundImage:
              photo != null && photo.isNotEmpty ? NetworkImage(photo) : null,
          child: photo == null || photo.isEmpty
              ? Text(
                  initial,
                  style: TextStyle(
                    color: _primary,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                  ),
                )
              : null,
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: Material(
            color: _primary,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _saving ? null : _changePhoto,
              child: SizedBox(
                width: 29,
                height: 29,
                child: Icon(
                  _saving
                      ? Icons.hourglass_top_rounded
                      : Icons.camera_alt_outlined,
                  color: Colors.white,
                  size: 15,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================

  Widget _sectionTitle(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: _ink,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              color: _muted,
              fontSize: 11,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TEXT FIELD
  // ============================================================

  Widget _textField({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization capitalization = TextCapitalization.none,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: capitalization,
      enabled: !_saving,
      style: TextStyle(
        color: _ink,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 19, color: _muted),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _primary, width: 1.4),
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Profil Saya',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: theme.scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 36),
        children: [
          // PROFILE SUMMARY
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 22,
            ),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: _border),
            ),
            child: Column(
              children: [
                _buildAvatar(),
                const SizedBox(height: 13),
                Text(
                  widget.nameController.text.trim().isEmpty
                      ? 'Pengguna DayFlow'
                      : widget.nameController.text.trim(),
                  style: TextStyle(
                    color: _ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user?.email ?? 'Email tidak tersedia',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11.5,
                  ),
                ),
                if (_saving) ...[
                  const SizedBox(height: 14),
                  const LinearProgressIndicator(minHeight: 2),
                ],
              ],
            ),
          ),

          const SizedBox(height: 25),

          _sectionTitle(
            'Informasi pribadi',
            'Informasi yang digunakan pada profil kamu.',
          ),

          // PERSONAL INFORMATION
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _border),
            ),
            child: Column(
              children: [
                _textField(
                  label: 'Nama lengkap',
                  hint: 'Masukkan nama lengkap',
                  icon: Icons.person_outline_rounded,
                  controller: widget.nameController,
                  capitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 13),
                _textField(
                  label: 'Username',
                  hint: 'Masukkan username',
                  icon: Icons.alternate_email_rounded,
                  controller: widget.usernameController,
                ),
                const SizedBox(height: 13),
                _textField(
                  label: 'Nomor telepon',
                  hint: '08xxxxxxxxxx',
                  icon: Icons.phone_outlined,
                  controller: widget.phoneController,
                  keyboardType: TextInputType.phone,
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // SAVE BUTTON
          SizedBox(
            height: 49,
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _saveProfile,
              style: FilledButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 19,
                      height: 19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Simpan perubahan',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// PROFILE INFORMATION PAGE
// ============================================================

class _ProfileInformationPage extends StatelessWidget {
  const _ProfileInformationPage({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  // Combine heading with its following paragraph.
  // This prevents large empty gaps between headings and content.
  List<String> get _sections {
    final parts = message
        .split('\n\n')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();

    final result = <String>[];

    for (int i = 0; i < parts.length; i++) {
      final current = parts[i];

      if (current.startsWith('## ') && i + 1 < parts.length) {
        result.add('$current\n${parts[++i]}');
      } else {
        result.add(current);
      }
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    Widget buildSection(String raw) {
      final lines = raw.split('\n');
      final hasHeading = lines.first.startsWith('## ');

      final heading = hasHeading ? lines.first.substring(3).trim() : '';

      final body = hasHeading ? lines.skip(1).join('\n').trim() : raw;

      return Padding(
        padding: const EdgeInsets.only(bottom: 17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (heading.isNotEmpty) ...[
              Text(
                heading,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                  letterSpacing: -.2,
                ),
              ),
              if (body.isNotEmpty) const SizedBox(height: 6),
            ],
            if (body.isNotEmpty)
              SelectableText(
                body,
                style: theme.textTheme.bodyMedium?.copyWith(
                  height: 1.55,
                  color: scheme.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 17,
          ),
        ),
        backgroundColor: theme.scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
        children: [
          // INFORMATION HEADER
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: .5),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 43,
                  height: 43,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: scheme.primary,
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
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Informasi DayFlow',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 23),

          // INFORMATION CONTENT
          ..._sections.map(buildSection),

          const SizedBox(height: 2),

          Center(
            child: Text(
              'DayFlow',
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
