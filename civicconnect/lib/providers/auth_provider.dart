import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  User? _user;
  bool _isLoading = false;
  String? _errorMessage;
  String? _appUserId; // email as identifier for Firestore-based auth
  bool _isAdmin = false; // track if current user is admin
  
  User? get user => _user;
  bool get isLoggedIn => _user != null || _appUserId != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get appUserId => _appUserId;
  bool get isAdmin => _isAdmin;
  
  // Check if user should be automatically logged in
  Future<bool> checkAutoLogin() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedEmail = prefs.getString('saved_user_email');
      return savedEmail != null && savedEmail.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  // Restore user session from saved email
  Future<void> restoreUserSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedEmail = prefs.getString('saved_user_email');
      if (savedEmail != null && savedEmail.isNotEmpty) {
        _appUserId = savedEmail;
        notifyListeners();
        print('User session restored: $savedEmail');
      }
    } catch (e) {
      print('Error restoring user session: $e');
    }
  }
  
  AuthProvider() {
    _auth.authStateChanges().listen((User? user) {
      _user = user;
      notifyListeners();
    });
    // Initialize auth state immediately
    _initializeAuthState();
  }

  // Initialize authentication state synchronously
  void _initializeAuthState() {
    _setLoading(true);
    _loadSavedAuthStateSync();
  }

  // Load saved auth state synchronously
  void _loadSavedAuthStateSync() {
    SharedPreferences.getInstance().then((prefs) {
      final savedEmail = prefs.getString('saved_user_email');
      if (savedEmail != null && savedEmail.isNotEmpty) {
        _appUserId = savedEmail;
        print('Restored user session: $savedEmail');
      }
      _setLoading(false);
    }).catchError((e) {
      print('Error loading saved auth state: $e');
      _setLoading(false);
    });
  }

  // Load saved authentication state on app start
  Future<void> _loadSavedAuthState() async {
    try {
      _setLoading(true);
      final prefs = await SharedPreferences.getInstance();
      final savedEmail = prefs.getString('saved_user_email');
      
      if (savedEmail != null && savedEmail.isNotEmpty) {
        _appUserId = savedEmail;
        print('Restored user session: $savedEmail');
      }
      _setLoading(false);
    } catch (e) {
      print('Error loading saved auth state: $e');
      _setLoading(false);
    }
  }

  // Save authentication state
  Future<void> _saveAuthState(String email) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('saved_user_email', email);
    } catch (e) {
      print('Error saving auth state: $e');
    }
  }

  // Clear saved authentication state
  Future<void> _clearSavedAuthState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('saved_user_email');
    } catch (e) {
      print('Error clearing saved auth state: $e');
    }
  }
  
  // Sign in against custom Firestore collection (app_users)
  Future<bool> signInWithEmail(String email, String password) async {
    try {
      _setLoading(true);
      _clearError();
      
      final passwordHash = _hashPassword(password);
      final query = await _firestore
          .collection('app_users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (query.docs.isEmpty) {
        _setError('No user found with this email address.');
        return false;
      }

      final data = query.docs.first.data();
      if (data['passwordHash'] != passwordHash) {
        _setError('Incorrect password. Please try again.');
        return false;
      }

      // Update last login timestamp
      try {
        await _firestore.collection('app_users').doc(query.docs.first.id).set({
          'lastLoginAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {}

      _appUserId = email;
      await _saveAuthState(email);
      notifyListeners();
      return true;
    } on FirebaseException catch (e) {
      _setError('Login failed. Check Firestore rules/permission. (${e.code})');
      return false;
    } catch (e) {
      _setError('An unexpected error occurred. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Sign up into custom Firestore collection (app_users)
  Future<bool> signUpWithEmail(String email, String password) async {
    try {
      _setLoading(true);
      _clearError();

      // Check if user already exists
      final existing = await _firestore
          .collection('app_users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();
      if (existing.docs.isNotEmpty) {
        _setError('This email is already registered. Try logging in instead.');
        return false;
      }

      final passwordHash = _hashPassword(password);
      await _firestore.collection('app_users').add({
        'email': email,
        'passwordHash': passwordHash,
        'createdAt': FieldValue.serverTimestamp(),
        'lastLoginAt': FieldValue.serverTimestamp(),
        'role': 'user',
      });

      _appUserId = email;
      await _saveAuthState(email);
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Failed to create account. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  // Send OTP to email
  Future<bool> sendOTP(String email) async {
    try {
      _setLoading(true);
      _clearError();
      
      // For demo purposes, we'll simulate OTP sending
      // In a real app, you would integrate with a service like Firebase Auth
      // or a third-party OTP service
      await Future.delayed(const Duration(seconds: 2));
      
      // Store email for verification
      _tempEmail = email;
      
      return true;
    } catch (e) {
      _setError('Failed to send OTP. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  // Verify OTP
  Future<bool> verifyOTP(String otp) async {
    try {
      _setLoading(true);
      _clearError();
      
      // For demo purposes, accept any 6-digit OTP
      if (otp.length == 6 && RegExp(r'^\d+$').hasMatch(otp)) {
        // Create or sign in user
        if (_tempEmail != null) {
          await _createOrSignInUser(_tempEmail!);
          _tempEmail = null;
          return true;
        }
      }
      
      _setError('Invalid OTP. Please try again.');
      return false;
    } catch (e) {
      _setError('OTP verification failed. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  // Create or sign in user
  Future<void> _createOrSignInUser(String email) async {
    try {
      // Try to create new user first
      // Deprecated for custom app auth; keep for potential future use with Firebase Auth
      throw Exception('Disabled');
    } catch (e) {
      // If user already exists, try to sign in
      rethrow;
    }
  }
  
  // Save user data to Firestore
  Future<void> _saveUserToFirestore() async {
    if (_auth.currentUser == null) return;
    
    try {
      await _firestore.collection('users').doc(_auth.currentUser!.uid).set({
        'email': _auth.currentUser!.email,
        'displayName': _auth.currentUser!.displayName ?? 'User',
        'createdAt': FieldValue.serverTimestamp(),
        'lastLoginAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      _setError('Failed to save user profile. Please try again.');
    }
  }
  
  // Admin authentication using Firebase Auth only
  Future<bool> signInAsAdmin(String email, String password) async {
    try {
      _setLoading(true);
      _clearError();
      
      print('🔐 Starting admin authentication for: $email');
      
      // Sign in with Firebase Auth directly
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      print('✅ Firebase Auth successful: ${credential.user?.email}');
      
      if (credential.user != null) {
        _user = credential.user;
        _isAdmin = true;
        _appUserId = email;
        
        // Try to save auth state, but don't fail if it doesn't work
        try {
          await _saveAuthState(email);
        } catch (e) {
          print('⚠️ Warning: Could not save auth state: $e');
        }
        
        notifyListeners();
        print('✅ Admin authentication completed successfully');
        return true;
      }
      
      print('❌ No user returned from Firebase Auth');
      _setError('Admin authentication failed.');
      return false;
    } catch (e) {
      print('❌ Admin authentication error: $e');
      String errorMessage = 'Admin login failed. Please try again.';
      
      // Handle specific Firebase Auth errors
      if (e.toString().contains('user-not-found')) {
        errorMessage = 'No admin account found with this email.';
      } else if (e.toString().contains('wrong-password')) {
        errorMessage = 'Incorrect password. Please try again.';
      } else if (e.toString().contains('invalid-email')) {
        errorMessage = 'Invalid email address.';
      } else if (e.toString().contains('user-disabled')) {
        errorMessage = 'This admin account has been disabled.';
      } else if (e.toString().contains('too-many-requests')) {
        errorMessage = 'Too many attempts. Please try again later.';
      } else if (e.toString().contains('PigeonUserDetails')) {
        // Handle the specific type casting error
        errorMessage = 'Authentication successful but session setup failed. Please try again.';
        // Still try to set the user as admin even if there's a type casting issue
        _user = _auth.currentUser;
        _isAdmin = true;
        _appUserId = email;
        notifyListeners();
        return true;
      }
      
      _setError(errorMessage);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      _setLoading(true);
      // Clear both FirebaseAuth and custom session if present
      try { await _auth.signOut(); } catch (_) {}
      _tempEmail = null;
      _user = null;
      _appUserId = null;
      _isAdmin = false;
      await _clearSavedAuthState();
      notifyListeners();
    } catch (e) {
      _setError('Failed to sign out. Please try again.');
    } finally {
      _setLoading(false);
    }
  }
  
  // Helper methods
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
  
  void _setError(String error) {
    _errorMessage = error;
    notifyListeners();
  }
  
  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }
  
  String _getErrorMessage(String errorCode) {
    switch (errorCode) {
      case 'user-not-found':
        return 'No user found with this email address.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'invalid-email':
        return 'Invalid email address.';
      case 'email-already-in-use':
        return 'This email is already registered. Try logging in instead.';
      case 'weak-password':
        return 'Password is too weak. Please use at least 6 characters.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'operation-not-allowed':
        return 'This sign-in method is not allowed.';
      default:
        return 'An error occurred. Please try again.';
    }
  }
  
  // Temporary email storage for OTP flow
  String? _tempEmail;

  // Hash password using SHA256
  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = crypto.sha256.convert(bytes);
    return digest.toString();
  }
}
