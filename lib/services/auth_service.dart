import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import 'database_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final DatabaseService _dbService = DatabaseService();

  // Get current Firebase user
  User? get currentUser => _auth.currentUser;

  // Stream of auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Register new user and create their Firestore profile
  Future<UserModel?> registerWithEmail({
    required String name,
    required String email,
    required String password,
    required String role, // 'contractor' or 'client'
    String phone = '',
  }) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      User? user = result.user;
      if (user != null) {
        UserModel newUser = UserModel(
          uid: user.uid,
          name: name.trim(),
          email: email.trim(),
          role: role,
          createdAt: DateTime.now(),
        );

        // Save profile document into Firestore 'users' collection
        await _dbService.saveUser(newUser);
        return newUser;
      }
      return null;
    } catch (e) {
      throw Exception('Registration failed: $e');
    }
  }

  // Sign in existing user
  Future<UserModel?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      User? user = result.user;
      if (user != null) {
        return await _dbService.getUser(user.uid);
      }
      return null;
    } catch (e) {
      throw Exception('Login failed: $e');
    }
  }

  // In lib/services/auth_service.dart:
  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }
  // Sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }
}