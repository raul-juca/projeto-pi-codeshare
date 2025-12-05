// Caminho: lib/main.dart

import 'package:flutter/material.dart';
import 'app.dart'; // Seu app.dart

import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FirebaseOptions finalOptions = DefaultFirebaseOptions.currentPlatform;

  finalOptions = FirebaseOptions(
    apiKey: finalOptions.apiKey,
    appId: finalOptions.appId,
    messagingSenderId: finalOptions.messagingSenderId,
    projectId: finalOptions.projectId,
    authDomain: finalOptions.authDomain,
    storageBucket: 'gs://piflutter-3fb3c.firebasestorage.app',
    databaseURL: finalOptions.databaseURL,
    measurementId: finalOptions.measurementId,
  );

  await Firebase.initializeApp(options: finalOptions);

  runApp(const CodeShareApp());
}
