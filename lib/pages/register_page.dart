import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../services/firestore_service.dart';
import '../services/input_limits.dart';
import 'verify_email_page.dart';

const Color _primary = Color(0xFF6C5CE7);
const Color _secondary = Color(0xFFA29BFE);
const Color _text = Color(0xFF171A33);
const Color _muted = Color(0xFF68708E);

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _acceptedTerms = false;


  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    if (name.isEmpty || email.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
      _showMessage('Lütfen tüm alanları doldur.');
      return;
    }

    final passwordProblem = passwordPolicyProblem(password);
    if (passwordProblem != null) {
      _showMessage(passwordProblem);
      return;
    }

    if (name.length > InputLimits.nameMaxChars) {
      _showMessage('Ad Soyad en fazla ${InputLimits.nameMaxChars} karakter olabilir.');
      return;
    }

    if (password != confirmPassword) {
      _showMessage('Şifreler eşleşmiyor.');
      return;
    }

    if (!_acceptedTerms) {
      _showMessage('Devam etmek için kullanım koşullarını kabul etmelisin.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user;

      if (user != null) {
        await user.updateDisplayName(name);
        await user.reload();
        await FirestoreService.createUserDocumentIfNotExists(user, name: name);
        // Günlük kayıt e-posta doğrulandıktan sonra (AuthGate / doğrulama
        // ekranı) oluşturulur; Firestore kuralları doğrulama ister.
        await user.sendEmailVerification();
      }

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const VerifyEmailPage()),
        (_) => false,
      );
    } on FirebaseAuthException catch (e) {
      _showMessage(_mapFirebaseAuthError(e));
    } catch (e) {
      if (kDebugMode) debugPrint('Kayıt hatası: $e');
      _showMessage('Beklenmeyen bir hata oluştu. Lütfen tekrar dene.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _mapFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'Bu e-posta zaten kullanımda.';
      case 'invalid-email':
        return 'Geçersiz e-posta adresi.';
      case 'weak-password':
      case 'password-does-not-meet-requirements':
        return 'Daha güçlü bir şifre gir.';
      case 'network-request-failed':
        return 'İnternet bağlantını kontrol et.';
      case 'too-many-requests':
        return 'Çok fazla deneme yapıldı. Biraz bekleyip tekrar dene.';
      default:
        return 'Kayıt yapılamadı. Lütfen tekrar dene.';
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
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
                      const SizedBox(height: 6),
                      const _BrandHeader(),
                      const SizedBox(height: 38),
                      const Text(
                        'Hesap Oluştur',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _text,
                          fontSize: 38,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.8,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Beslenme, öğün ve spor takibine başlamak için bilgilerini gir.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: _muted, fontSize: 17, height: 1.42, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 34),
                      _AuthInput(controller: _nameController, hintText: 'Ad Soyad', icon: Icons.person_outline_rounded),
                      const SizedBox(height: 14),
                      _AuthInput(controller: _emailController, hintText: 'E-posta adresin', icon: Icons.mail_outline_rounded, keyboardType: TextInputType.emailAddress),
                      const SizedBox(height: 14),
                      _AuthInput(
                        controller: _passwordController,
                        hintText: 'Şifre',
                        icon: Icons.lock_outline_rounded,
                        obscureText: _obscurePassword,
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: const Color(0xFF7D84A2)),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _AuthInput(
                        controller: _confirmPasswordController,
                        hintText: 'Şifreni tekrar gir',
                        icon: Icons.lock_outline_rounded,
                        obscureText: _obscureConfirmPassword,
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                          icon: Icon(_obscureConfirmPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: const Color(0xFF7D84A2)),
                        ),
                      ),
                      const SizedBox(height: 18),
                      InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => setState(() => _acceptedTerms = !_acceptedTerms),
                        child: Row(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: _acceptedTerms ? _primary : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: _acceptedTerms ? _primary : const Color(0xFFB8B6D3), width: 2),
                              ),
                              child: _acceptedTerms ? const Icon(Icons.check_rounded, color: Colors.white, size: 18) : null,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: RichText(
                                text: const TextSpan(
                                  style: TextStyle(color: _muted, fontWeight: FontWeight.w700, height: 1.35),
                                  children: [
                                    TextSpan(text: 'Kullanım Koşulları'),
                                    TextSpan(text: ' ve ', style: TextStyle(color: _muted)),
                                    TextSpan(text: 'Gizlilik Politikası', style: TextStyle(color: _primary, fontWeight: FontWeight.w900)),
                                    TextSpan(text: '’nı kabul ediyorum.', style: TextStyle(color: _muted)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 26),
                      _GradientButton(text: 'Kayıt Ol', isLoading: _isLoading, onPressed: _register),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('Zaten hesabın var mı?', style: TextStyle(color: _muted, fontWeight: FontWeight.w700)),
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Giriş Yap', style: TextStyle(fontWeight: FontWeight.w900)),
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
  const _AuthInput({required this.controller, required this.hintText, required this.icon, this.keyboardType, this.obscureText = false, this.suffixIcon});
  final TextEditingController controller;
  final String hintText;
  final IconData icon;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? suffixIcon;
  @override
  Widget build(BuildContext context) => Container(
        height: 64,
        decoration: BoxDecoration(
          color: const Color(0xFFFFFFFF),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFDCD5FF), width: 1.2),
          boxShadow: [BoxShadow(color: _primary.withValues(alpha: 0.06), blurRadius: 20, offset: const Offset(0, 10))],
        ),
        child: TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          cursorColor: _primary,
          style: const TextStyle(color: Color(0xFF171A33), fontWeight: FontWeight.w800, fontSize: 16.5),
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFFFFFFFF),
            hintText: hintText,
            hintStyle: const TextStyle(color: Color(0xFF7F86A5), fontWeight: FontWeight.w700),
            prefixIcon: Container(
              margin: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: const Color(0xFFF1ECFF), borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: _primary),
            ),
            suffixIcon: suffixIcon,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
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
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [_secondary, _primary]), borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: _primary.withValues(alpha: 0.23), blurRadius: 24, offset: const Offset(0, 13))]),
          child: ElevatedButton(
            onPressed: isLoading ? null : onPressed,
            style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, disabledBackgroundColor: Colors.transparent, shadowColor: Colors.transparent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
            child: isLoading ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5)) : Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          ),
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
