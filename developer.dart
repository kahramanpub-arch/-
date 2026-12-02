import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

class DeveloperScreen extends StatelessWidget {
  const DeveloperScreen({super.key});

  Widget _item(BuildContext context, IconData icon, String label, String value) {
    return ListTile(
      leading: Icon(icon, color: kRoyal),
      title: Text(label, style: const TextStyle(fontSize: 13, color: Colors.black54)),
      subtitle: Text(value,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: kNavy)),
      trailing: IconButton(
        icon: const Icon(Icons.copy, size: 20),
        onPressed: () {
          Clipboard.setData(ClipboardData(text: value));
          snack(context, 'কপি হয়েছে');
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: gradientAppBar('ডেভেলপার পরিচিতি'),
      bottomNavigationBar: const AppFooter(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 8),
          Center(
            child: Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(shape: BoxShape.circle, gradient: kGradient),
              child: const Icon(Icons.person, color: Colors.white, size: 56),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                _item(context, Icons.badge, 'নাম', 'মোহাম্মদ আমীমুল ইহসান'),
                const Divider(height: 1),
                _item(context, Icons.email, 'ইমেইল', 'ihshansayed03@gmail.com'),
                const Divider(height: 1),
                _item(context, Icons.phone_android, 'মোবাইল', '01841458520'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
