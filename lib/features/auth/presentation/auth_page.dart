
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/auth_service.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final AuthService _auth = AuthService();

  bool _isLoading = false;

  static const Color primary = Color(0xFF2563EB);
  static const Color background = Color(0xFFF8FAFC);
  static const Color heading = Color(0xFF172B4D);
  static const Color secondary = Color(0xFF64748B);

  Future<void> _signInWithGoogle() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      final result = await _auth.signInWithGoogle();

      if (!mounted) return;

      if (result == null) {
        _showMessage('Login dibatalkan.');
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      _showMessage(_authError(e));
    } catch (e) {
      if (!mounted) return;
      _showMessage('Login Google gagal. Periksa koneksi internet.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _authError(FirebaseAuthException e) {
    switch (e.code) {
      case 'account-exists-with-different-credential':
        return 'Akun sudah terdaftar dengan metode login lain.';
      case 'invalid-credential':
        return 'Kredensial login tidak valid.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan.';
      case 'network-request-failed':
        return 'Periksa koneksi internet Anda.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi nanti.';
      default:
        return e.message ?? 'Terjadi kesalahan saat login.';
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF172033),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  Widget _googleLogo() {
    return SvgPicture.network(
      'https://www.gstatic.com/firebasejs/ui/2.0.0/images/auth/google.svg',
      width: 23,
      height: 23,
      fit: BoxFit.contain,
      placeholderBuilder: (context) => const SizedBox(
        width: 23,
        height: 23,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }

  Widget _buildLogo() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(13),
      child: Image.asset(
        'assets/images/dayflow_logo.jpg',
        width: 54,
        height: 54,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.bolt_rounded,
              color: primary,
              size: 30,
            ),
          );
        },
      ),
    );
  }

  Widget _buildLanguageBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.language_rounded,
            color: primary,
            size: 17,
          ),
          SizedBox(width: 7),
          Text(
            'Indonesia',
            style: TextStyle(
              color: heading,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIllustration() {
    return SizedBox(
      width: double.infinity,
      height: 270,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background circle
          Container(
            width: 235,
            height: 235,
            decoration: BoxDecoration(
              color: const Color(0xFFDBEAFE).withValues(alpha: 0.65),
              shape: BoxShape.circle,
            ),
          ),

          // Decorative circles
          Positioned(
            top: 20,
            left: 35,
            child: _decorationCircle(13),
          ),
          Positioned(
            top: 45,
            right: 38,
            child: _decorationCircle(9),
          ),
          Positioned(
            bottom: 28,
            left: 65,
            child: _decorationCircle(8),
          ),

          // Main workspace card
          Container(
            width: 235,
            height: 170,
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: const Color(0xFFE2E8F0),
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1E40AF).withValues(alpha: 0.09),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(
                        Icons.dashboard_rounded,
                        color: primary,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 9),
                    const Text(
                      'My Workspace',
                      style: TextStyle(
                        color: heading,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.more_horiz_rounded,
                      color: secondary,
                    ),
                  ],
                ),

                const SizedBox(height: 17),

                Row(
                  children: [
                    _featureCard(
                      icon: Icons.folder_rounded,
                      label: 'Files',
                      color: const Color(0xFF3978F6),
                    ),
                    const SizedBox(width: 10),
                    _featureCard(
                      icon: Icons.chat_bubble_rounded,
                      label: 'Chat',
                      color: const Color(0xFF10B981),
                    ),
                  ],
                ),

                const SizedBox(height: 13),

                _placeholderLine(130),
                const SizedBox(height: 7),
                _placeholderLine(85),
              ],
            ),
          ),

          // Floating file icon
          Positioned(
            left: 12,
            top: 48,
            child: _floatingIcon(
              Icons.description_rounded,
              const Color(0xFF3978F6),
            ),
          ),

          // Floating chat icon
          Positioned(
            right: 9,
            top: 67,
            child: _floatingIcon(
              Icons.forum_rounded,
              const Color(0xFF10B981),
            ),
          ),

          // Floating success icon
          Positioned(
            right: 35,
            bottom: 14,
            child: _floatingIcon(
              Icons.check_circle_rounded,
              const Color(0xFFF59E0B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _decorationCircle(double size) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Color(0xFF93C5FD),
        shape: BoxShape.circle,
      ),
    );
  }

  Widget _featureCard({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        height: 45,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 17),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholderLine(double width) {
    return Container(
      width: width,
      height: 6,
      decoration: BoxDecoration(
        color: const Color(0xFFE8EEF7),
        borderRadius: BorderRadius.circular(20),
      ),
    );
  }

  Widget _floatingIcon(IconData icon, Color color) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFE5EAF2),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Icon(
        icon,
        color: color,
        size: 24,
      ),
    );
  }

  Widget _buildGoogleButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _signInWithGoogle,
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: primary.withValues(alpha: 0.6),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 23,
                height: 23,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _googleLogo(),
                  const SizedBox(width: 12),
                  const Text(
                    'Lanjutkan dengan Google',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 26,
                vertical: 20,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 40,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildLogo(),
                        _buildLanguageBadge(),
                      ],
                    ),

                    const SizedBox(height: 34),

                    // Heading
                    const Text(
                      'Selamat datang\ndi DayFlow.',
                      style: TextStyle(
                        color: heading,
                        fontSize: 32,
                        height: 1.18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                      ),
                    ),

                    const SizedBox(height: 13),

                    const Text(
                      'Satu ruang untuk mengatur pekerjaan, '
                      'menyimpan file, dan berkolaborasi '
                      'dengan lebih mudah.',
                      style: TextStyle(
                        color: secondary,
                        fontSize: 14,
                        height: 1.7,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Illustration
                    _buildIllustration(),

                    const SizedBox(height: 20),

                    // Login title
                    const Text(
                      'Mulai perjalananmu',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: heading,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    const SizedBox(height: 7),

                    const Text(
                      'Masuk menggunakan akun Google kamu.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: secondary,
                        fontSize: 12,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Google button
                    _buildGoogleButton(),

                    const SizedBox(height: 18),

                    // Security information
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.shield_outlined,
                          size: 16,
                          color: Color(0xFF64748B),
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            'Login aman menggunakan akun Google.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: secondary,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 26),

                    // Footer
                    Text.rich(
                      const TextSpan(
                        style: TextStyle(
                          color: secondary,
                          fontSize: 11,
                          height: 1.6,
                        ),
                        children: [
                          TextSpan(
                            text: 'Dengan melanjutkan, kamu menyetujui ',
                          ),
                          TextSpan(
                            text: 'Ketentuan Layanan',
                            style: TextStyle(
                              color: primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          TextSpan(text: ' dan '),
                          TextSpan(
                            text: 'Kebijakan Privasi',
                            style: TextStyle(
                              color: primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          TextSpan(text: ' DayFlow.'),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 12),

                    Text(
                      '© ${DateTime.now().year} DayFlow',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: secondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
