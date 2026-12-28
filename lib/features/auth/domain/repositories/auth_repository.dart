
import '../entities/app_user.dart';

abstract class AuthRepository {
  Stream<AppUser?> authStateChanges();

  Future<AppUser> register({
    required String shopName,
    required String ownerName,
    required String email,
    required String password,
    String? phone,
  });

  Future<AppUser> signIn({
    required String email,
    required String password,
  });

  Future<void> sendEmailVerification();

  Future<bool> reloadAndCheckVerification();

  Future<void> sendPasswordResetEmail(String email);

  Future<void> signOut();
}
