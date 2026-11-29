import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'main_shell.dart';
import 'landing_page.dart';
import 'services/api_service.dart';
import 'services/favorite_store.dart';
import 'services/session_service.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: colors.primary),
            ),
          );
        }

        final user = snapshot.data;

        if (user != null) {
          return AuthSyncGate(key: ValueKey(user.uid), user: user);
        }

        Session.instance.clear();
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => FavoriteStore.instance.clear(),
        );
        return const LandingPage();
      },
    );
  }
}

class AuthSyncGate extends StatefulWidget {
  final User user;

  const AuthSyncGate({super.key, required this.user});

  @override
  State<AuthSyncGate> createState() => _AuthSyncGateState();
}

class _AuthSyncGateState extends State<AuthSyncGate> {
  late Future<void> _syncFuture;

  @override
  void initState() {
    super.initState();
    _syncFuture = _syncAccount();
  }

  Future<void> _syncAccount() async {
    final response = await ApiService.instance.syncAuth();

    if (response.data is Map && response.data['success'] != true) {
      throw Exception(response.data['message'] ?? 'Sinkronisasi akun gagal');
    }
    // Ambil profil + role (user / admin / owner) dari backend
    await Session.instance.load();
  }

  void _retrySync() {
    setState(() {
      _syncFuture = _syncAccount();
    });
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _syncFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Menyiapkan akun kamu...'),
                ],
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_rounded, size: 48),
                    const SizedBox(height: 16),
                    const Text(
                      'Sinkronisasi akun gagal',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _retrySync,
                      child: const Text('Coba Lagi'),
                    ),
                    TextButton(onPressed: _logout, child: const Text('Keluar')),
                  ],
                ),
              ),
            ),
          );
        }

        return const MainShell();
      },
    );
  }
}
