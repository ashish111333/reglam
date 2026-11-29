import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_profile.dart';

/// Manages the signed-in user's `users/{uid}` document in Firestore.
class UserProfileService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  UserProfileService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  /// Ensures the user has a Firebase Auth session (anonymous if needed)
  /// and an initialized `users/{uid}` document in Firestore.
  Future<UserProfile> ensureUserDocument() async {
    User? user = _auth.currentUser;
    if (user == null) {
      final credential = await _auth.signInAnonymously();
      user = credential.user!;
    }

    final docRef = _users.doc(user.uid);
    final snapshot = await docRef.get();
    if (!snapshot.exists) {
      await docRef.set(UserProfile.toCreateMap());
      final created = await docRef.get();
      return UserProfile.fromFirestore(created);
    }
    return UserProfile.fromFirestore(snapshot);
  }

  /// Fetches the current user's profile, or null if not signed in / not created.
  Future<UserProfile?> fetchProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    final snapshot = await _users.doc(user.uid).get();
    if (!snapshot.exists) return null;
    return UserProfile.fromFirestore(snapshot);
  }

  /// Streams real-time updates to the current user's `users/{uid}` document.
  Stream<UserProfile?> watchProfile() {
    final user = _auth.currentUser;
    if (user == null) return const Stream<UserProfile?>.empty();
    return _users.doc(user.uid).snapshots().map((snap) {
      if (!snap.exists) return null;
      return UserProfile.fromFirestore(snap);
    });
  }

  /// Updates only the client-mutable beauty profile fields allowed by `firestore.rules`.
  Future<void> updateBeautyProfile({
    SkinTone? skinTone,
    Undertone? undertone,
    SkinType? skinType,
    EyeShape? eyeShape,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      await ensureUserDocument();
    }
    final uid = _auth.currentUser!.uid;
    await _users.doc(uid).update(
      UserProfile.toUpdateMap(
        skinTone: skinTone,
        undertone: undertone,
        skinType: skinType,
        eyeShape: eyeShape,
      ),
    );
  }
}
