import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _name = TextEditingController();
  bool _register = false;
  bool _busy = false;
  bool _hide = true;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final app = AppState.instance;
    try {
      if (_register) {
        await app.register(_email.text.trim(), _pass.text, _name.text);
      } else {
        await app.login(_email.text.trim(), _pass.text);
      }
      if (mounted) Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (mounted) snack(context, authErrorBn(e.code));
    } catch (e) {
      if (mounted) snack(context, 'সমস্যা হয়েছে: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgot() async {
    final email = _email.text.trim();
    if (email.isEmpty) {
      snack(context, 'আগে ইমেইল লিখুন');
      return;
    }
    try {
      await AppState.instance.resetPassword(email);
      if (mounted) snack(context, 'পাসওয়ার্ড রিসেটের লিংক ইমেইলে পাঠানো হয়েছে');
    } on FirebaseAuthException catch (e) {
      if (mounted) snack(context, authErrorBn(e.code));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = AppState.instance.firebaseReady;
    return Scaffold(
      appBar: gradientAppBar(_register ? 'সাইন আপ' : 'লগইন করুন'),
      bottomNavigationBar: const AppFooter(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!ready)
            Card(
              color: Colors.amber.shade100,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'Firebase এখনো কনফিগার করা হয়নি। lib/firebase_options.dart এ আপনার '
                  'Firebase তথ্য বসান (README দেখুন)। তার আগে লগইন ও ক্লাউড সেভ কাজ করবে না।',
                ),
              ),
            ),
          SectionCard(
            title: _register ? 'নতুন অ্যাকাউন্ট' : 'আপনার অ্যাকাউন্টে প্রবেশ করুন',
            icon: Icons.account_circle,
            children: [
              Form(
                key: _form,
                child: Column(
                  children: [
                    if (_register) ...[
                      TextFormField(
                        controller: _name,
                        decoration: const InputDecoration(
                          labelText: 'মাদরাসার নাম (ঐচ্ছিক)',
                          hintText: 'খালি রাখলে ডিফল্ট নাম ব্যবহার হবে',
                          prefixIcon: Icon(Icons.school),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'ইমেইল',
                        prefixIcon: Icon(Icons.email),
                      ),
                      validator: (v) =>
                          (v == null || !v.contains('@')) ? 'সঠিক ইমেইল দিন' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _pass,
                      obscureText: _hide,
                      decoration: InputDecoration(
                        labelText: 'পাসওয়ার্ড',
                        prefixIcon: const Icon(Icons.lock),
                        suffixIcon: IconButton(
                          icon: Icon(_hide ? Icons.visibility : Icons.visibility_off),
                          onPressed: () => setState(() => _hide = !_hide),
                        ),
                      ),
                      validator: (v) =>
                          (v == null || v.length < 6) ? 'কমপক্ষে ৬ অক্ষর দিন' : null,
                    ),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: (_busy || !ready) ? null : _submit,
                      child: _busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                            )
                          : Text(_register ? 'সাইন আপ করুন' : 'লগইন'),
                    ),
                    if (!_register)
                      TextButton(
                        onPressed: ready ? _forgot : null,
                        child: const Text('পাসওয়ার্ড ভুলে গেছেন?'),
                      ),
                    TextButton(
                      onPressed: () => setState(() => _register = !_register),
                      child: Text(_register
                          ? 'আগে থেকেই অ্যাকাউন্ট আছে? লগইন করুন'
                          : 'অ্যাকাউন্ট নেই? সাইন আপ করুন'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
