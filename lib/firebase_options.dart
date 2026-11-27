import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Firebase configuration options generated from `google-services.json` and
/// `GoogleService-Info.plist` for project `xperiencefxapp`.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyB-p5RA0bqpEfa-FsG46myqwzJbqbT1-Fc',
    appId: '1:822099537021:android:8f3778d7ca131200815514',
    messagingSenderId: '822099537021',
    projectId: 'xperiencefxapp',
    storageBucket: 'xperiencefxapp.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyACKW3eeW8PGQM_eo3bXIqGHzMyWINcJFU',
    appId: '1:822099537021:ios:7ca4b0641924a539815514',
    messagingSenderId: '822099537021',
    projectId: 'xperiencefxapp',
    storageBucket: 'xperiencefxapp.firebasestorage.app',
    iosBundleId: 'com.xperiencefx.app',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyB-p5RA0bqpEfa-FsG46myqwzJbqbT1-Fc',
    appId: '1:822099537021:android:8f3778d7ca131200815514',
    messagingSenderId: '822099537021',
    projectId: 'xperiencefxapp',
    authDomain: 'xperiencefxapp.firebaseapp.com',
    storageBucket: 'xperiencefxapp.firebasestorage.app',
  );
}
