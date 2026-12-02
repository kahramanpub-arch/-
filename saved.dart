import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../export/export_service.dart';
import '../models.dart';
import '../services/cloud.dart';
import '../theme.dart';
import 'auth.dart';
import 'fatwa_form.dart';

class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppState.instance;
    return Scaffold(
      appBar: gradientAppBar('সংরক্ষিত ফতোয়া'),
      bottomNavigationBar: const AppFooter(),
      body: ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final user = app.user;
          if (user == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.lock_outline, size: 56, color: kRoyal),
                    const SizedBox(height: 12),
                    const Text(
                      'সংরক্ষিত ফতোয়া দেখতে লগইন করুন',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const AuthScreen()),
                      ),
                      child: const Text('লগইন করুন'),
                    ),
                  ],
                ),
              ),
            );
          }
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: Cloud.fatwas(user.uid).orderBy('updatedAt', descending: true).snapshots(),
            builder: (context, snap) {
              if (snap.hasError) {
                return Center(child: Text('লোড করা যায়নি: ${snap.error}'));
              }
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              final docs = snap.data!.docs;
              if (docs.isEmpty) {
                return const Center(child: Text('এখনো কোনো ফতোয়া সংরক্ষিত নেই'));
              }
              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: docs.length,
                itemBuilder: (context, i) => _FatwaTile(
                  fatwa: Cloud.fromDoc(docs[i]),
                  uid: user.uid,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _FatwaTile extends StatelessWidget {
  final Fatwa fatwa;
  final String uid;
  const _FatwaTile({required this.fatwa, required this.uid});

  Future<void> _export(BuildContext context, {required bool pdf}) async {
    snack(context, 'ফাইল তৈরি হচ্ছে...');
    try {
      final path = await ExportService.exportAndSave(fatwa, pdf: pdf);
      if (context.mounted && path != null) snack(context, 'ফাইল সংরক্ষিত হয়েছে');
    } catch (e) {
      if (context.mounted) snack(context, 'এক্সপোর্ট ব্যর্থ: $e');
    }
  }

  Future<void> _delete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('মুছে ফেলবেন?'),
        content: const Text('এই ফতোয়াটি স্থায়ীভাবে মুছে যাবে।'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('না')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('মুছুন')),
        ],
      ),
    );
    if (ok == true && fatwa.id != null) await Cloud.delete(uid, fatwa.id!);
  }

  @override
  Widget build(BuildContext context) {
    final title = fatwa.subject.isEmpty ? '(বিষয় নেই)' : fatwa.subject;
    final sub = [
      if (fatwa.date.isNotEmpty) fatwa.date,
      if (fatwa.questioner.isNotEmpty) fatwa.questioner,
    ].join(' • ');
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
        leading: const CircleAvatar(
          backgroundColor: kRoyal,
          child: Icon(Icons.article, color: Colors.white),
        ),
        title: Text(title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold, color: kNavy)),
        subtitle: sub.isEmpty ? null : Text(sub),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => FatwaFormScreen(fatwa: fatwa)),
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (v) {
            switch (v) {
              case 'open':
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => FatwaFormScreen(fatwa: fatwa)),
                );
                break;
              case 'pdf':
                _export(context, pdf: true);
                break;
              case 'docx':
                _export(context, pdf: false);
                break;
              case 'del':
                _delete(context);
                break;
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'open', child: Text('খুলুন / সম্পাদনা')),
            PopupMenuItem(value: 'pdf', child: Text('পিডিএফ ডাউনলোড')),
            PopupMenuItem(value: 'docx', child: Text('ওয়ার্ড ডাউনলোড')),
            PopupMenuItem(value: 'del', child: Text('মুছুন')),
          ],
        ),
      ),
    );
  }
}
