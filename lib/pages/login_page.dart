import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'forgot_password_page.dart';
import 'register_page.dart';

const Color _primary = Color(0xFF6C5CE7);
const Color _secondary = Color(0xFFA29BFE);
const Color _text = Color(0xFF171A33);
const Color _muted = Color(0xFF68708E);

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _rememberMe = false;


  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showMessage('Lütfen e-posta ve şifre gir.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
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
      case 'user-disabled':
        return 'Bu kullanıcı hesabı devre dışı bırakılmış.';
      // Hesabın var olup olmadığı ele verilmesin diye aynı mesaj.
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'E-posta veya şifre hatalı.';
      case 'too-many-requests':
        return 'Çok fazla başarısız deneme yapıldı. Bir süre bekleyip tekrar dene ya da şifreni sıfırla.';
      case 'network-request-failed':
        return 'İnternet bağlantını kontrol et.';
      default:
        return 'Giriş yapılamadı. Lütfen tekrar dene.';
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
                padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: Column(
                    children: [
                      const SizedBox(height: 14),
                      const _BrandHeader(),
                      const SizedBox(height: 42),
                      const Text(
                        'Hoş Geldin 👋',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _text,
                          fontSize: 40,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Beslenme, öğün ve spor takibini kolayca yönet, daha iyi hisset.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _muted,
                          fontSize: 18,
                          height: 1.45,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 42),
                      _AuthInput(
                        controller: _emailController,
                        hintText: 'E-posta adresin',
                        icon: Icons.mail_outline_rounded,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 16),
                      _AuthInput(
                        controller: _passwordController,
                        hintText: 'Şifre',
                        icon: Icons.lock_outline_rounded,
                        obscureText: _obscurePassword,
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          icon: Icon(
                            _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                            color: const Color(0xFF7D84A2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => setState(() => _rememberMe = !_rememberMe),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: _rememberMe ? _primary : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: _rememberMe ? _primary : const Color(0xFFB8B6D3), width: 2),
                              ),
                              child: _rememberMe ? const Icon(Icons.check_rounded, color: Colors.white, size: 18) : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Text('Beni hatırla', style: TextStyle(color: _text, fontWeight: FontWeight.w700)),
                          const Spacer(),
                          TextButton(
                            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ForgotPasswordPage())),
                            child: const Text('Şifremi unuttum?', style: TextStyle(fontWeight: FontWeight.w900)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _GradientButton(text: 'Giriş Yap', isLoading: _isLoading, onPressed: _login),
                      const SizedBox(height: 16),
                      _OutlineButton(
                        text: 'Hesap Oluştur',
                        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegisterPage())),
                      ),
                      const SizedBox(height: 28),
                      RichText(
                        textAlign: TextAlign.center,
                        text: const TextSpan(
                          style: TextStyle(color: _muted, fontSize: 13.5, height: 1.45, fontWeight: FontWeight.w600),
                          children: [
                            TextSpan(text: 'Giriş yaparak '),
                            TextSpan(text: 'Kullanım Koşulları', style: TextStyle(color: _primary, fontWeight: FontWeight.w900)),
                            TextSpan(text: ' ve '),
                            TextSpan(text: 'Gizlilik Politikası', style: TextStyle(color: _primary, fontWeight: FontWeight.w900)),
                            TextSpan(text: '’nı kabul etmiş olursun.'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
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
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_secondary, _primary], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [BoxShadow(color: _primary.withValues(alpha: 0.18), blurRadius: 24, offset: const Offset(0, 12))],
          ),
          child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 36),
        ),
        const SizedBox(width: 14),
        const Text('EVita', style: TextStyle(color: _text, fontSize: 52, fontWeight: FontWeight.w900, letterSpacing: -1.4)),
      ],
    );
  }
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
  Widget build(BuildContext context) {
    return Container(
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
        obscureText: obscureText,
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
          suffixIcon: suffixIcon,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 21),
        ),
      ),
    );
  }
}

class _GradientButton extends StatelessWidget {
  const _GradientButton({required this.text, required this.isLoading, required this.onPressed});
  final String text;
  final bool isLoading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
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
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          ),
          child: isLoading
              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
              : Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        ),
      ),
    );
  }
}

class _OutlineButton extends StatelessWidget {
  const _OutlineButton({required this.text, required this.onPressed});
  final String text;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: _primary,
          side: const BorderSide(color: _primary, width: 1.3),
          backgroundColor: Colors.white.withValues(alpha: 0.62),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
        child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
      ),
    );
  }
}

class _AuthBackground extends StatelessWidget {
  const _AuthBackground();
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _AuthBackgroundPainter(), child: const SizedBox.expand());
}

class _AuthBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()
      ..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.white, Color(0xFFFBF8FF), Color(0xFFF7F5FF)]).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bg);
    canvas.drawCircle(Offset(size.width * -0.05, size.height * 0.05), size.width * 0.30, Paint()..color = _secondary.withValues(alpha: 0.18));
    canvas.drawCircle(Offset(size.width * 0.94, size.height * 0.90), size.width * 0.33, Paint()..color = _secondary.withValues(alpha: 0.15));
    canvas.drawCircle(Offset(size.width * 0.18, size.height * 0.18), 7, Paint()..color = _secondary.withValues(alpha: 0.45));
    canvas.drawCircle(Offset(size.width * 0.82, size.height * 0.30), 4, Paint()..color = _primary.withValues(alpha: 0.25));
    final wavePaint = Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = _secondary.withValues(alpha: 0.22);
    final path = Path()
      ..moveTo(0, size.height * 0.93)
      ..cubicTo(size.width * 0.25, size.height * 0.88, size.width * 0.38, size.height * 1.02, size.width * 0.64, size.height * 0.94)
      ..cubicTo(size.width * 0.82, size.height * 0.89, size.width * 0.92, size.height * 1.00, size.width, size.height * 0.93);
    canvas.drawPath(path, wavePaint);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
