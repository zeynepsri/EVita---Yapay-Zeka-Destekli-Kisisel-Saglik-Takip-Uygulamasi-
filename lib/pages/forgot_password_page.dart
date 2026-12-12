import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'auth_success_page.dart';

const Color _primary = Color(0xFF6C5CE7);
const Color _secondary = Color(0xFFA29BFE);
const Color _text = Color(0xFF171A33);
const Color _muted = Color(0xFF68708E);

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _emailController = TextEditingController();
  bool _isLoading = false;


  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendResetMail() async {
    final email = _emailController.text.trim();

    if (email.isEmpty) {
      _showMessage('Lütfen e-posta adresini gir.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      try {
        await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      } on FirebaseAuthException catch (e) {
        // Kayıtlı olmayan adres için de başarı ekranı gösterilir; böylece
        // bu ekran hangi e-postaların kayıtlı olduğunu ele vermez.
        if (e.code != 'user-not-found') rethrow;
      }
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => AuthSuccessPage(
            title: 'E-posta Gönderildi',
            message:
                'Bu adrese kayıtlı bir hesap varsa şifre sıfırlama bağlantısını gönderdik. Gelen kutunu (ve gereksiz klasörünü) kontrol et.',
            primaryButtonText: 'Tamam',
            secondaryButtonText: 'Giriş ekranına dön',
            onPrimaryPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
            onSecondaryPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
          ),
        ),
      );
    } on FirebaseAuthException catch (e) {
      _showMessage(_mapFirebaseAuthError(e));
    } catch (_) {
      _showMessage('Beklenmeyen bir hata oluştu.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _mapFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Geçersiz e-posta formatı.';
      case 'too-many-requests':
        return 'Çok fazla deneme yapıldı. Biraz bekleyip tekrar dene.';
      case 'network-request-failed':
        return 'İnternet bağlantını kontrol et.';
      default:
        return 'İşlem başarısız. Lütfen tekrar dene.';
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBFAFF),
      body: Stack(
        children: [
          const Positioned.fill(child: _AuthBackground()),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 22),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: Column(
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton.filled(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.arrow_back_rounded),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white.withValues(alpha: 0.82),
                            foregroundColor: _text,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const _BrandHeader(),
                      const SizedBox(height: 54),
                      const Text(
                        'Şifremi Unuttum',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _text,
                          fontSize: 38,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.8,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'E-posta adresini gir, sana şifre sıfırlama bağlantısı gönderelim.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _muted,
                          fontSize: 18,
                          height: 1.45,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 44),
                      _AuthInput(
                        controller: _emailController,
                        hintText: 'E-posta adresin',
                        icon: Icons.mail_outline_rounded,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 26),
                      _GradientButton(
                        text: 'Sıfırlama Bağlantısı Gönder',
                        isLoading: _isLoading,
                        onPressed: _sendResetMail,
                      ),
                      const SizedBox(height: 14),
                      _OutlineButton(
                        text: 'Giriş Ekranına Dön',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(height: 28),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.info_outline_rounded, color: _primary, size: 20),
                          SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Bağlantı birkaç dakika içinde gelmezse spam klasörünü kontrol et.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: _muted, height: 1.4, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();
  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_secondary, _primary], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 34),
          ),
          const SizedBox(width: 14),
          const Text('EVita', style: TextStyle(color: _text, fontSize: 48, fontWeight: FontWeight.w900, letterSpacing: -1.2)),
        ],
      );
}

class _AuthInput extends StatelessWidget {
  const _AuthInput({required this.controller, required this.hintText, required this.icon, this.keyboardType});
  final TextEditingController controller;
  final String hintText;
  final IconData icon;
  final TextInputType? keyboardType;
  @override
  Widget build(BuildContext context) => Container(
        height: 66,
        decoration: BoxDecoration(
          color: const Color(0xFFFFFFFF),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFDCD5FF), width: 1.2),
          boxShadow: [BoxShadow(color: _primary.withValues(alpha: 0.07), blurRadius: 24, offset: const Offset(0, 12))],
        ),
        child: TextField(
          controller: controller,
          keyboardType: keyboardType,
          cursorColor: _primary,
          style: const TextStyle(color: Color(0xFF171A33), fontWeight: FontWeight.w800, fontSize: 16.5),
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFFFFFFFF),
            hintText: hintText,
            hintStyle: const TextStyle(color: Color(0xFF7F86A5), fontWeight: FontWeight.w700),
            prefixIcon: Container(
              margin: const EdgeInsets.all(11),
              decoration: BoxDecoration(color: const Color(0xFFF1ECFF), borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: _primary),
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 21),
          ),
        ),
      );
}

class _GradientButton extends StatelessWidget {
  const _GradientButton({required this.text, required this.isLoading, required this.onPressed});
  final String text;
  final bool isLoading;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 62,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_secondary, _primary]),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [BoxShadow(color: _primary.withValues(alpha: 0.23), blurRadius: 24, offset: const Offset(0, 13))],
          ),
          child: ElevatedButton(
            onPressed: isLoading ? null : onPressed,
            style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, disabledBackgroundColor: Colors.transparent, shadowColor: Colors.transparent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
            child: isLoading ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5)) : Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
          ),
        ),
      );
}

class _OutlineButton extends StatelessWidget {
  const _OutlineButton({required this.text, required this.onPressed});
  final String text;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 58,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(foregroundColor: _primary, side: const BorderSide(color: _primary, width: 1.3), backgroundColor: Colors.white.withValues(alpha: 0.62), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
          child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
        ),
      );
}

class _AuthBackground extends StatelessWidget {
  const _AuthBackground();
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _AuthBackgroundPainter(), child: const SizedBox.expand());
}

class _AuthBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.white, Color(0xFFFBF8FF), Color(0xFFF7F5FF)]).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bg);
    canvas.drawCircle(Offset(size.width * -0.04, size.height * 0.05), size.width * 0.30, Paint()..color = _secondary.withValues(alpha: 0.18));
    canvas.drawCircle(Offset(size.width * 0.94, size.height * 0.90), size.width * 0.33, Paint()..color = _secondary.withValues(alpha: 0.15));
    final wavePaint = Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = _secondary.withValues(alpha: 0.22);
    final path = Path()..moveTo(0, size.height * 0.93)..cubicTo(size.width * 0.25, size.height * 0.88, size.width * 0.38, size.height * 1.02, size.width * 0.64, size.height * 0.94)..cubicTo(size.width * 0.82, size.height * 0.89, size.width * 0.92, size.height * 1.00, size.width, size.height * 0.93);
    canvas.drawPath(path, wavePaint);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
