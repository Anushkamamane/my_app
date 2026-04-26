import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  Future<User?> login(String email, String password) async {
    var res = await _auth.signInWithEmailAndPassword(
        email: email, password: password);
    return res.user;
  }

  Future<String> getRole(String uid) async {
    var doc = await _db.collection('users').doc(uid).get();
    return doc['role'];
  }
}
