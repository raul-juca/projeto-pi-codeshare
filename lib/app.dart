// Caminho: lib/app.dart

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'modules/auth/main_page_wrapper.dart';
import 'modules/auth/login_page.dart';
import 'modules/auth/register_page.dart';

// Import da sua nova Splash Screen
import 'modules/feed/splash_entrada.dart';

class CodeShareApp extends StatelessWidget {
  const CodeShareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CodeShare',
      debugShowCheckedModeBanner: false,

      // --- TEMA CLARO ---
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorSchemeSeed: const Color(0xFF5E60CE),
        // 🟢 NOVO: Configuração da Notificação Flutuante
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating, // Faz flutuar
          backgroundColor: Colors.grey[800],
          contentTextStyle: const TextStyle(color: Colors.white),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),

      // --- TEMA ESCURO  ---
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFF5E60CE),
        useMaterial3: true,
        // 🟢 NOVO: Configuração da Notificação Flutuante
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating, // Faz flutuar
          backgroundColor: Colors.grey[900], // Fundo escuro
          contentTextStyle: const TextStyle(color: Colors.white),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),

      // --- LOCALIZAÇÃO (IDIOMAS) ---
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en', ''), Locale('pt', 'BR')],

      // --- ROTAS DE NAVEGAÇÃO ---
      initialRoute: '/',

      routes: {
        // Rota da Splash
        '/': (context) => const SplashScreen(),
        // Rotas de Autenticação
        '/login': (context) => const LoginPage(),
        '/register': (context) => const RegisterPage(),

        // Rota Principal (pós-login)
        '/feed': (context) => const MainPageWrapper(),
      },
    );
  }
}
