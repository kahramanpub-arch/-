import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models.dart';

class Cloud {
  static CollectionReference<Map<String, dynamic>> fatwas(String uid) =>
      FirebaseFirestore.instance.collection('users').doc(uid).collection('fatwas');

  /// সেভ করে। ইন্টারনেট না থাকলে লেখাটি ফোনে কিউতে থাকে এবং
  /// অনলাইনে এলে নিজে থেকেই আপলোড হয় (synced = false)।
  static Future<({String id, bool synced})> save(String uid, Fatwa f) async {
    final ref = f.id == null ? fatwas(uid).doc() : fatwas(uid).doc(f.id);
    final data = f.toMap();
    data['updatedAt'] = FieldValue.serverTimestamp();
    if (f.id == null) data['createdAt'] = FieldValue.serverTimestamp();
    var synced = true;
    try {
      await ref.set(data, SetOptions(merge: true)).timeout(const Duration(seconds: 12));
    } on TimeoutException {
      synced = false;
    }
    return (id: ref.id, synced: synced);
  }

  static Future<void> delete(String uid, String id) async {
    try {
      await fatwas(uid).doc(id).delete().timeout(const Duration(seconds: 10));
    } on TimeoutException {
      // অফলাইনে থাকলে অনলাইনে এলে মুছে যাবে
    }
  }

  static Fatwa fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) =>
      Fatwa.fromMap(d.data(), id: d.id);
}
