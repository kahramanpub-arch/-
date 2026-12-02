import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../app_state.dart';
import '../export/doc_model.dart';
import '../models.dart';
import '../theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _name = TextEditingController();
  final _addr = TextEditingController();
  Uint8List? _logo;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final p = AppState.instance.profile;
    _name.text = p.madrasahName;
    _addr.text = p.address;
    _logo = p.logo;
  }

  @override
  void dispose() {
    _name.dispose();
    _addr.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (x == null) return;
      final raw = await x.readAsBytes();
      final png = await normalizeLogo(raw);
      if (png == null) {
        if (mounted) snack(context, 'ছবিটি পড়া যায়নি। অন্য ছবি দিন।');
        return;
      }
      setState(() => _logo = png);
    } catch (e) {
      if (mounted) snack(context, 'ছবি নেওয়া যায়নি: $e');
    }
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await AppState.instance.saveProfile(name: _name.text, address: _addr.text, logo: _logo);
      if (mounted) snack(context, 'সেটিংস সংরক্ষিত হয়েছে');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
    await AppState.instance.logout();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final user = AppState.instance.user;
    return Scaffold(
      appBar: gradientAppBar('প্রোফাইল ও মাদরাসা সেটিংস'),
      bottomNavigationBar: const AppFooter(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionCard(
            title: 'অ্যাকাউন্ট',
            icon: Icons.account_circle,
            children: [
              Text(user?.email ?? 'লগইন করা নেই', style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: user == null ? null : _logout,
                icon: const Icon(Icons.logout),
                label: const Text('লগআউট'),
              ),
            ],
          ),
          SectionCard(
            title: 'মাদরাসা / প্রতিষ্ঠান',
            icon: Icons.school,
            children: [
              TextField(
                controller: _name,
                decoration: const InputDecoration(
                  labelText: 'মাদরাসার নাম',
                  hintText: 'খালি রাখলে ডিফল্ট ৩-ভাষার হেডার ব্যবহার হবে',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _addr,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'ঠিকানা',
                  hintText: _name.text.trim().isEmpty ? kDefaultAddress : 'মাদরাসার ঠিকানা',
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: kRoyal.withOpacity(0.4)),
                    ),
                    child: _logo == null
                        ? const Icon(Icons.image, size: 36, color: Colors.black38)
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(11),
                            child: Image.memory(_logo!, fit: BoxFit.contain),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      children: [
                        OutlinedButton.icon(
                          onPressed: _pickLogo,
                          icon: const Icon(Icons.upload),
                          label: const Text('লোগো আপলোড'),
                        ),
                        if (_logo != null)
                          TextButton(
                            onPressed: () => setState(() => _logo = null),
                            child: const Text('লোগো সরান'),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          FilledButton.icon(
            onPressed: _busy ? null : _save,
            icon: const Icon(Icons.save),
            label: const Text('সংরক্ষণ করুন'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => setState(() {
              _name.clear();
              _addr.clear();
              _logo = null;
            }),
            child: const Text('ডিফল্ট সেটিংসে ফিরে যান'),
          ),
        ],
      ),
    );
  }
}
