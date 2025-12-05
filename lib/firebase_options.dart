// Caminho: lib/firebase_options.dart

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android; // 💡 Retorna a nova seção 'android'
      case TargetPlatform.iOS:
        return ios; // 💡 Retorna a nova seção 'ios'
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        return linux;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  // --- CONFIGURAÇÃO WEB ---
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyD-BgJjlSDjY8-MQTKWiNPdqUcMLgU70CY',
    appId: '1:477835952843:web:ebadc3d4967b0e06f4114e',
    messagingSenderId: '477835952843',
    projectId: 'piflutter-3fb3c',
    authDomain: 'piflutter-3fb3c.firebaseapp.com',
    storageBucket: 'piflutter-3fb3c.firebasestorage.app',
  );

  // ---  CONFIGURAÇÃO ANDROID (USANDO DADOS DO google-services.json) ---
  static const FirebaseOptions android = FirebaseOptions(
    // 💡 Chaves extraídas do seu google-services.json para o Android
    apiKey: 'AIzaSyCLPyfWuJ7s4U02ZGnJtxPUZNj20WgA4zI',
    appId: '1:477835952843:android:e3190b4d38b52b6ff4114e',
    messagingSenderId: '477835952843',
    projectId: 'piflutter-3fb3c',
    storageBucket: 'piflutter-3fb3c.firebasestorage.app',
  );

  // --- CONFIGURAÇÃO IOS (Padrão para manter a estrutura) ---
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyD-BgJjlSDjY8-MQTKWiNPdqUcMLgU70CY',
    appId: '1:477835952843:ios:IOS_APP_ID_AQUI',
    messagingSenderId: '477835952843',
    projectId: 'piflutter-3fb3c',
    storageBucket: 'piflutter-3fb3c.firebasestorage.app',
  );

  // --- OUTRAS PLATAFORMAS  ---
  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyD-BgJjlSDjY8-MQTKWiNPdqUcMLgU70CY',
    appId: '1:477835952843:macos:MACOS_APP_ID_AQUI',
    messagingSenderId: '477835952843',
    projectId: 'piflutter-3fb3c',
    storageBucket: 'piflutter-3fb3c.firebasestorage.app',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyD-BgJjlSDjY8-MQTKWiNPdqUcMLgU70CY',
    appId: '1:477835952843:windows:WINDOWS_APP_ID_AQUI',
    messagingSenderId: '477835952843',
    projectId: 'piflutter-3fb3c',
    storageBucket: 'piflutter-3fb3c.firebasestorage.app',
  );

  static const FirebaseOptions linux = FirebaseOptions(
    apiKey: 'AIzaSyD-BgJjlSDjY8-MQTKWiNPdqUcMLgU70CY',
    appId: '1:477835952843:linux:LINUX_APP_ID_AQUI',
    messagingSenderId: '477835952843',
    projectId: 'piflutter-3fb3c',
    storageBucket: 'piflutter-3fb3c.firebasestorage.app',
  );
}
