import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:udhaar_khata/features/auth/presentation/providers/auth_provider.dart';
import 'package:udhaar_khata/features/auth/presentation/pages/login_screen.dart';
import 'package:udhaar_khata/features/auth/presentation/pages/email_verification_screen.dart';
import 'package:udhaar_khata/features/dashboard/presentation/pages/dashboard_screen.dart';
import 'package:udhaar_khata/features/sync/presentation/providers/sync_manager.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    return authState.when(
      loading: () => const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      ),
      error: (error, stackTrace) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: Colors.red,
                  size: 45,
                ),
                const SizedBox(height: 12),
                const Text('Unable to check your account.'),
                const SizedBox(height: 8),
                Text(
                  error.toString(),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    ref.invalidate(authStateProvider);
                  },
                  child: const Text('Try Again'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (user) {
        if (user == null) {
          return const LoginScreen();
        }

        if (!user.emailVerified) {
          return const EmailVerificationScreen();
        }

        return SyncManager(
          ownerUid: user.uid,
          child: DashboardScreen(user: user),
        );
      },
    );
  }
}