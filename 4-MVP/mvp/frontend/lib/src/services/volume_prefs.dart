// lib/src/services/volume_prefs.dart
//
// Guarda no aparelho o volume escolhido nos players de som (sons ambiente
// e sleepcasts), para o app lembrar da última escolha.

import 'package:shared_preferences/shared_preferences.dart';

class VolumePrefs {
  static const String _chave = 'volume_sons';
  static const double padrao = 0.8;

  static Future<double> carregar() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getDouble(_chave) ?? padrao).clamp(0.0, 1.0).toDouble();
  }

  static Future<void> salvar(double volume) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_chave, volume.clamp(0.0, 1.0).toDouble());
  }
}
