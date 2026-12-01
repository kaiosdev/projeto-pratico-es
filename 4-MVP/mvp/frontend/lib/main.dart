import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'firebase_options.dart';
import 'splash_screen.dart';
import 'screens/notifications_screen.dart';
import 'src/services/notification_service.dart';

void main() async {
  // Garante que os bindings nativos estejam prontos antes de chamar código assíncrono
  WidgetsFlutterBinding.ensureInitialized();

  // Evita erro caso o Firebase já tenha sido inicializado anteriormente
  // (pode ocorrer em hot restart durante o desenvolvimento).
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase já estava inicializado. Ignorando erro: $e');
  }

  // Lembrete diário local: inicializa e reagenda com as preferências salvas
  try {
    await NotificationService.inicializar();
    await (await NotificationSettings.load()).aplicarLembrete();
  } catch (e) {
    debugPrint('Notificações indisponíveis: $e');
  }

  // ProviderScope injeta o Riverpod para o gerenciamento de estado
  runApp(const ProviderScope(child: SlowDownApp()));
}

class SlowDownApp extends StatelessWidget {
  const SlowDownApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SlowDown',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: const Color(0xFFF5C842),
      ),
      home: const SplashScreen(),
    );
  }
}