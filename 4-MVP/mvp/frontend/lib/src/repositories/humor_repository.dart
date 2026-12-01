import 'package:dio/dio.dart';
import '../services/api_client.dart';

/// Chamadas da API de registro emocional (US-06): POST, GET e DELETE /humor.
/// Recebe e devolve Map no mesmo formato de EmotionalEntry.toJson(), para
/// não depender das telas.
class HumorRepository {
  final Dio _client;

  HumorRepository([Dio? client]) : _client = client ?? criarDio();

  Future<void> enviar(Map<String, dynamic> registro) async {
    await _client.post('/humor', data: {
      'id': registro['id'],
      'escala': registro['escala'],
      'emoji': registro['emoji'],
      'label': registro['label'],
      'cor_hex': registro['colorHex'],
      'nota': registro['nota'],
      // Envia em UTC para não ter problema de fuso entre app e servidor
      'data': DateTime.parse(registro['date'] as String).toUtc().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> listar() async {
    final response = await _client.get('/humor');
    final lista = response.data['registros'] as List;
    return lista.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> apagarTodos() async {
    await _client.delete('/humor');
  }
}
