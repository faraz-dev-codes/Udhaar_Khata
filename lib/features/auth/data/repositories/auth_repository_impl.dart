
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:udhaar_khata/features/auth/domain/entities/app_user.dart';
import 'package:udhaar_khata/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final FirebaseAuth firebaseAuth;
  final FirebaseFirestore firestore;

  AuthRepositoryImpl({
    required this.firebaseAuth,
    required this.firestore,
  });

  AppUser _toAppUser(
      User user, {
        String shopName = '',
        String ownerName = '',
        String? phone,
      }) {
    return AppUser(
      uid: user.uid,
      shopName: shopName,
      ownerName: ownerName,
      email: user.email ?? '',
      phone: phone,
      emailVerified: user.emailVerified,
    );
  }

  @override
  Stream<AppUser?> authStateChanges() {
    return firebaseAuth.userChanges().asyncMap((user) async {
      if (user == null) return null;

      final profile = await firestore
          .collection('users')
          .doc(user.uid)
          .get();

      final data = profile.data() ?? {};

      return _toAppUser(
        user,
        shopName: data['shopName'] as String? ?? '',
        ownerName: data['ownerName'] as String? ?? '',
        phone: data['phone'] as String?,
      );
    });
  }

  @override
  Future<AppUser> register({
    required String shopName,
    required String ownerName,
    required String email,
    required String password,
    String? phone,
  }) async {
    final credential = await firebaseAuth
        .createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw Exception('Account creation failed.');
    }

    await user.updateDisplayName(ownerName.trim());

    await firestore.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'shopName': shopName.trim(),
      'ownerName': ownerName.trim(),
      'email': email.trim(),
      'phone': phone?.trim(),
      'emailVerified': false,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await user.sendEmailVerification();

    return _toAppUser(
      user,
      shopName: shopName.trim(),
      ownerName: ownerName.trim(),
      phone: phone,
    );
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await firebaseAuth
        .signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw Exception('Login failed.');
    }

    final profile = await firestore
        .collection('users')
        .doc(user.uid)
        .get();

    final data = profile.data() ?? {};

    return _toAppUser(
      user,
      shopName: data['shopName'] as String? ?? '',
      ownerName: data['ownerName'] as String? ?? '',
      phone: data['phone'] as String?,
    );
  }

  @override
  Future<void> sendEmailVerification() async {
    final user = firebaseAuth.currentUser;

    if (user == null) {
      throw Exception('No authenticated user found.');
    }

    await user.sendEmailVerification();
  }

  @override
  Future<bool> reloadAndCheckVerification() async {
    final user = firebaseAuth.currentUser;

    if (user == null) return false;

    await user.reload();

    final refreshedUser = firebaseAuth.currentUser;

    if (refreshedUser == null) return false;

    if (refreshedUser.emailVerified) {
      await firestore.collection('users')
          .doc(refreshedUser.uid)
          .set({
        'emailVerified': true,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    return refreshedUser.emailVerified;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await firebaseAuth.sendPasswordResetEmail(
      email: email.trim(),
    );
  }

  @override
  Future<void> signOut() async {
    await firebaseAuth.signOut();
  }
}
