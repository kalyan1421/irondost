// Firebase options for IronDost Admin (com.irondost.admin) in project irondost-app.
// Written from the Firebase SDK config on 9 Dec 2026, in the same shape `flutterfire configure` produces.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError('IronDost Admin has no web Firebase app.');
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError('IronDost Admin runs on iOS and Android only.');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDnJYTA08GGAbbxLoTXpmC_QUe1PocJJxU',
    appId: '1:264618787416:android:380c5f259703bb6ec7c02d',
    messagingSenderId: '264618787416',
    projectId: 'irondost-app',
    storageBucket: 'irondost-app.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBYx_wjAGeko9i1E_FoQNBNPF8UdJvNNDY',
    appId: '1:264618787416:ios:7d16527d0b0b9d14c7c02d',
    messagingSenderId: '264618787416',
    projectId: 'irondost-app',
    storageBucket: 'irondost-app.firebasestorage.app',
    iosClientId: '264618787416-jcap8475dm4l6dsq5rguf4d7dt7ucrim.apps.googleusercontent.com',
    iosBundleId: 'com.irondost.admin',
  );
}
