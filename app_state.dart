import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

class AppState extends ChangeNotifier {
  AppState._();
  static final AppState instance = AppState._();

  bool firebaseReady = false;
  User? user;
  Profile profile = Profile();
  StreamSubscription<User?>? _sub;

  Future<void> init({required bool firebaseReady}) async {
    this.firebaseReady = firebaseReady;
    final p = await SharedPreferences.getInstance();
    profile = Profile(
      madrasahName: p.getString('p_name') ?? '',
      address: p.getString('p_addr') ?? '',
      logo: _decode(p.getString('p_logo')),
    );
    if (firebaseReady) {
      user = FirebaseAuth.instance.currentUser;
      _sub = FirebaseAuth.instance.authStateChanges().listen((u) async {
        user = u;
        if (u != null) await _pullProfile(u.uid);
        notifyListeners();
      });
      if (user != null) _pullProfile(user!.uid).then((_) => notifyListeners());
    }
    notifyListeners();
  }

  Uint8List? _decode(String? b64) {
    if (b64 == null || b64.isEmpty) return null;
    try {
      return base64Decode(b64);
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveLocal() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('p_name', profile.madrasahName);
    await p.setString('p_addr', profile.address);
    await p.setString('p_logo', profile.logo == null ? '' : base64Encode(profile.logo!));
  }

  Future<void> _pullProfile(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get()
          .timeout(const Duration(seconds: 10));
      final d = doc.data();
      if (d != null) {
        profile = Profile(
          madrasahName: (d['madrasahName'] ?? '').toString(),
          address: (d['address'] ?? '').toString(),
          logo: _decode(d['logo'] as String?),
        );
        await _saveLocal();
      } else {
        await _pushProfile(uid);
      }
    } catch (e) {
      debugPrint('pullProfile: $e');
    }
  }

  Future<void> _pushProfile(String uid) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'email': user?.email ?? '',
        'madrasahName': profile.madrasahName,
        'address': profile.address,
        'logo': profile.logo == null ? '' : base64Encode(profile.logo!),
      }, SetOptions(merge: true)).timeout(const Duration(seconds: 10));
    } catch (e) {
      debugPrint('pushProfile: $e');
    }
  }

  Future<void> saveProfile({
    required String name,
    required String address,
    required Uint8List? logo,
  }) async {
    profile = Profile(madrasahName: name.trim(), address: address.trim(), logo: logo);
    await _saveLocal();
    if (user != null) await _pushProfile(user!.uid);
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> register(String email, String password, String madrasahName) async {
    profile = Profile(
      madrasahName: madrasahName.trim(),
      address: profile.address,
      logo: profile.logo,
    );
    await _saveLocal();
    await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: password);
  }

  Future<void> resetPassword(String email) async {
    await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
  }

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
    profile = Profile();
    await _saveLocal();
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

String authErrorBn(String code) {
  switch (code) {
    case 'invalid-email':
      return 'ইমেইল ঠিকানাটি সঠিক নয়।';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
      return 'ইমেইল বা পাসওয়ার্ড ভুল।';
    case 'email-already-in-use':
      return 'এই ইমেইল দিয়ে আগেই অ্যাকাউন্ট খোলা হয়েছে।';
    case 'weak-password':
      return 'পাসওয়ার্ড দুর্বল। কমপক্ষে ৬ অক্ষর দিন।';
    case 'network-request-failed':
      return 'ইন্টারনেট সংযোগ নেই।';
    case 'too-many-requests':
      return 'অনেকবার চেষ্টা করা হয়েছে। কিছুক্ষণ পরে আবার চেষ্টা করুন।';
    default:
      return 'সমস্যা হয়েছে ($code)।';
  }
}
