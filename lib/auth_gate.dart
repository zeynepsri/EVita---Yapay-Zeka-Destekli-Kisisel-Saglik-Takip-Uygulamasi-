import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'pages/home_page.dart';
import 'pages/login_page.dart';
import 'pages/verify_email_page.dart';
import 'services/firestore_service.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  // Kullanıcı hazırlığı her yeniden çizimde tekrar çalışmasın diye
  // kullanıcı başına bir kez oluşturulup saklanır.
  String? _preparedUid;
  Future<void>? _prepareFuture;

  Future<void> _prepareFor(User user) {
    if (_preparedUid != user.uid || _prepareFuture == null) {
      _preparedUid = user.uid;
      final future = _prepareUser(user);
      _prepareFuture = future;
      // Hata olursa sonraki çizimde yeniden denensin.
      future.catchError((_) {
        if (identical(_prepareFuture, future)) _prepareFuture = null;
      });
    }
    return _prepareFuture!;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final user = snapshot.data;

        if (user == null) {
          return const LoginPage();
        }

        if (!user.emailVerified) {
          return const VerifyEmailPage();
        }

        return FutureBuilder(
          future: _prepareFor(user),
          builder: (context, prepareSnapshot) {
            if (prepareSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (prepareSnapshot.hasError) {
              if (kDebugMode) {
                debugPrint('Kullanıcı hazırlama hatası: ${prepareSnapshot.error}');
              }
              return Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Kullanıcı verisi hazırlanamadı. Bağlantını kontrol edip tekrar dene.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => setState(() {}),
                          child: const Text('Tekrar Dene'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            return const HomePage();
          },
        );
      },
    );
  }

  Future<void> _prepareUser(User user) async {
    // Kurallar token'daki email_verified alanına bakar. Kullanıcı başka bir
    // cihazda/sekmede doğrulama yaptıysa token eski kalmış olabilir.
    final token = await user.getIdTokenResult();
    if (token.claims?['email_verified'] != true) {
      await user.getIdToken(true);
    }
    await FirestoreService.createUserDocumentIfNotExists(user);
    await FirestoreService.createDailyRecordIfNotExists();
  }
}