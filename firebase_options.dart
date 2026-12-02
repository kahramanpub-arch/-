import 'package:firebase_core/firebase_core.dart';

/// Firebase Console > Project settings > Your apps > Android app
/// থেকে নিচের মানগুলো কপি করে বসান (README দেখুন)।
/// এগুলো গোপন পাসওয়ার্ড নয়; অ্যাপের কনফিগারেশন তথ্য।
class DefaultFirebaseOptions {
  static const FirebaseOptions currentPlatform = FirebaseOptions(
    apiKey: 'YOUR_API_KEY',
    appId: 'YOUR_APP_ID',
    messagingSenderId: 'YOUR_SENDER_ID',
    projectId: 'YOUR_PROJECT_ID',
    storageBucket: 'YOUR_PROJECT_ID.appspot.com',
  );

  static bool get isConfigured =>
      currentPlatform.apiKey != 'YOUR_API_KEY' &&
      currentPlatform.projectId != 'YOUR_PROJECT_ID';
}
