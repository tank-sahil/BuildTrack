
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    return android;
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDEhB9ce1YmHnwE4BWlTCPTEiKkHZC7WBw',
    appId: '1:1093593599766:android:f043224e2f063caa5a4a37',
    messagingSenderId: '1093593599766',
    projectId: 'buildtrack-5963c',
    storageBucket: 'buildtrack-5963c.firebasestorage.app',
  );
}
