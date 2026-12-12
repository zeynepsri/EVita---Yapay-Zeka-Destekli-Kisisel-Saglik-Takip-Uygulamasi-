import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../services/firestore_service.dart';
import 'home_page.dart';
import 'login_page.dart';

class VerifyEmailPage extends StatefulWidget {
  const VerifyEmailPage({super.key});

  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends State<VerifyEmailPage> {
  bool _isSending = false;
  bool _isChecking = false;
  bool _isSigningOut = false;

  bool get _isBusy => _isSending || _isChecking || _isSigningOut;

  Future<void> _sendVerificationMail() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      await _goToLogin();
      return;
    }

    setState(() => _isSending = true);

    try {
      await user.sendEmailVerification();

      if (!mounted) return;
      _showMessage('Doğrulama maili tekrar gönderildi.');
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      _showMessage(
        e.code == 'too-many-requests'
            ? 'Çok fazla deneme yapıldı. Birkaç dakika bekleyip tekrar dene.'
            : 'Mail gönderilemedi. Lütfen biraz sonra tekrar dene.',
      );
    } catch (_) {
      if (!mounted) return;
      _showMessage('Beklenmeyen bir hata oluştu.');
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _checkVerification() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      await _goToLogin();
      return;
    }

    if (mounted) setState(() => _isChecking = true);

    try {
      await user.reload().timeout(const Duration(seconds: 8));
      final refreshedUser = FirebaseAuth.instance.currentUser;

      if (!mounted) return;

      if (refreshedUser == null) {
        await _goToLogin();
        return;
      }

      if (!refreshedUser.emailVerified) {
        _showMessage('E-posta henüz doğrulanmamış. Maildeki bağlantıya tıkladıktan sonra tekrar dene.');
        return;
      }

      _showMessage('E-posta başarıyla doğrulandı.');

      try {
        // Firestore kuralları token'daki email_verified alanına bakar; reload
        // bu alanı güncellemez, token'ı zorla yenilemek gerekir.
        await refreshedUser.getIdToken(true).timeout(const Duration(seconds: 8));
        await FirestoreService.createUserDocumentIfNotExists(refreshedUser)
            .timeout(const Duration(seconds: 8));
        await FirestoreService.createDailyRecordIfNotExists()
            .timeout(const Duration(seconds: 8));
      } catch (_) {
        // Kullanıcı doğrulandıysa Firestore hazırlığı daha sonra AuthGate içinde tekrar denenir.
      }

      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomePage()),
        (_) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      if (kDebugMode) debugPrint('Doğrulama kontrol hatası: ${e.code}');
      _showMessage('Kontrol sırasında bir hata oluştu. Lütfen tekrar dene.');
    } catch (e) {
      if (!mounted) return;
      if (kDebugMode) debugPrint('Doğrulama kontrol hatası: $e');
      _showMessage('Doğrulama durumu kontrol edilemedi. Bağlantını kontrol edip tekrar dene.');
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  Future<void> _goToLogin() async {
    if (mounted) setState(() => _isSigningOut = true);

    try {
      await FirebaseAuth.instance.signOut().timeout(const Duration(seconds: 5));
    } catch (_) {
      // Çıkış lokal olarak takılırsa bile kullanıcıyı giriş ekranına al.
    }

    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (_) => false,
    );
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
    final user = FirebaseAuth.instance.currentUser;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('E-posta Doğrulama'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Giriş ekranına dön',
            onPressed: _isBusy ? null : _goToLogin,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: isDark ? 0.18 : 0.10),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: colorScheme.primary.withValues(alpha: 0.22),
                    ),
                  ),
                  child: Icon(
                    Icons.mark_email_read_outlined,
                    size: 48,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'E-posta adresini doğrula',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Hesabını kullanmadan önce e-posta adresini doğrulamalısın. Maildeki bağlantıya tıkladıktan sonra aşağıdaki butonla kontrol edebilirsin.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: colorScheme.onSurface.withValues(alpha: 0.72),
                        height: 1.45,
                      ),
                ),
                const SizedBox(height: 12),
                Text(
                  user?.email ?? '',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colorScheme.primary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isBusy ? null : _checkVerification,
                    child: _isChecking
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.4),
                          )
                        : const Text('Doğrulamayı Kontrol Et'),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: _isBusy ? null : _sendVerificationMail,
                    child: _isSending
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.4),
                          )
                        : const Text('Doğrulama Mailini Tekrar Gönder'),
                  ),
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: _isBusy ? null : _goToLogin,
                  icon: _isSigningOut
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.arrow_back_rounded),
                  label: const Text('Giriş Ekranına Dön'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
