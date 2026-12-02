import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme.dart';
import 'auth.dart';
import 'developer.dart';
import 'fatwa_form.dart';
import 'profile.dart';
import 'saved.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _go(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppState.instance;
    return Scaffold(
      bottomNavigationBar: const AppFooter(),
      body: Container(
        decoration: const BoxDecoration(gradient: kGradient),
        child: SafeArea(
          bottom: false,
          child: ListenableBuilder(
            listenable: app,
            builder: (context, _) {
              final loggedIn = app.user != null;
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                children: [
                  Center(
                    child: Container(
                      width: 108,
                      height: 108,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipOval(child: Image.asset('assets/logo.png')),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'দারুল ইফতা',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    loggedIn ? app.user!.email ?? '' : 'ফতোয়া প্রস্তুত ও এক্সপোর্ট',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 26),
                  _MenuCard(
                    icon: loggedIn ? Icons.manage_accounts : Icons.login,
                    title: loggedIn ? 'প্রোফাইল ও মাদরাসা সেটিংস' : 'লগইন করুন',
                    subtitle: loggedIn
                        ? 'মাদরাসার নাম, ঠিকানা, লোগো, লগআউট'
                        : 'ইমেইল দিয়ে সাইন আপ / লগইন',
                    onTap: () => _go(
                      context,
                      loggedIn ? const ProfileScreen() : const AuthScreen(),
                    ),
                  ),
                  _MenuCard(
                    icon: Icons.edit_document,
                    title: 'ফতোয়া তৈরী করুন',
                    subtitle: 'নতুন ফতোয়া লিখুন, PDF/Word বানান',
                    onTap: () => _go(context, const FatwaFormScreen()),
                  ),
                  _MenuCard(
                    icon: Icons.folder_copy,
                    title: 'সংরক্ষিত ফতোয়া / প্রজেক্টসমূহ',
                    subtitle: 'খুলুন, সম্পাদনা করুন, এক্সপোর্ট করুন',
                    onTap: () => _go(context, const SavedScreen()),
                  ),
                  _MenuCard(
                    icon: Icons.info,
                    title: 'ডেভেলপার পরিচিতি',
                    subtitle: 'যোগাযোগের তথ্য',
                    onTap: () => _go(context, const DeveloperScreen()),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _MenuCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(shape: BoxShape.circle, gradient: kGradient),
                child: Icon(icon, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold, color: kNavy)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: const TextStyle(fontSize: 13, color: Colors.black54)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: kRoyal),
            ],
          ),
        ),
      ),
    );
  }
}
