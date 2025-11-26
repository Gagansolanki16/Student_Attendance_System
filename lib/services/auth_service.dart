// Import cloud_firestore at the top
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_project/services/database_service.dart';

class AuthService with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final DatabaseService _db = DatabaseService();
  
  // Add this line to access Firestore
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? _user;
  bool _isLoading = false;

  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null;

  AuthService() {
    _auth.authStateChanges().listen(_onAuthStateChanged);
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  Future<void> _onAuthStateChanged(User? user) async {
    _user = user;
    notifyListeners();
  }

  Future<String?> signUp({
    required String fullName,
    required String email,
    required String password,
    required String role,
  }) async {
    _setLoading(true);
    try {
      UserCredential cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      if (cred.user != null) {
        // This is correct: your DatabaseService saves the user with a role
        await _db.createUser(uid: cred.user!.uid, fullName: fullName, email: email, role: role);
      }
      _setLoading(false);
      return null;
    } on FirebaseAuthException catch (e) {
      _setLoading(false);
      return e.message;
    }
  }

  // vvv --- REPLACE YOUR OLD LOGIN FUNCTION WITH THIS --- vvv

  // We change this function to return a Map.
  // This map will hold the role OR an error.
  Future<Map<String, dynamic>> login({required String email, required String password}) async {
    _setLoading(true);
    try {
      // 1. Sign in the user
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(email: email, password: password);
      User? user = userCredential.user;

      if (user != null) {
        // 2. Get the user's document from Firestore
        // We assume your 'users' collection is what DatabaseService writes to
        DocumentSnapshot userDoc = await _firestore.collection('users').doc(user.uid).get();

        if (userDoc.exists) {
          // 3. Get the role from the document
          String role = userDoc.get('role');
          
          // 4. Return success WITH the role
          _setLoading(false);
          return {'role': role, 'error': null};
        } else {
          _setLoading(false);
          return {'role': null, 'error': 'User data not found.'};
        }
      }
      _setLoading(false);
      return {'role': null, 'error': 'User not found.'};

    } on FirebaseAuthException catch (e) {
      // 5. Return failure with the error message
      _setLoading(false);
      return {'role': null, 'error': e.message};
    }
  }

  // ^^^ --- END OF NEW LOGIN FUNCTION --- ^^^

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<String?> sendPasswordResetEmail({required String email}) async {
    _setLoading(true);
    try {
      await _auth.sendPasswordResetEmail(email: email);
      _setLoading(false);
      return null; // Indicates success
    } on FirebaseAuthException catch (e) {
      _setLoading(false);
      return e.message; // Return the error message to the UI
    }
  }
}