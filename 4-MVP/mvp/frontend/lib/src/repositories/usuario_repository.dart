import 'package:dio/dio.dart';
import '../services/api_client.dart';

/// Perfil e plano do usuário logado (GET /usuarios/me e PUT /usuarios/me/plano).
/// Devolve o JSON da API: { "usuario": {...}, "assinatura": {...} ou null }.
class UsuarioRepository {
  final Dio _client;

  UsuarioRepository([Dio? client]) : _client = client ?? criarDio();

  Future<Map<String, dynamic>> obterPerfil() async {
    final response = await _client.get('/usuarios/me');
    return Map<String, dynamic>.from(response.data as Map);
  }

  /// plano: 'mensal', 'anual' ou 'nenhum' (cancelar)
  Future<Map<String, dynamic>> alterarPlano(String plano) async {
    final response = await _client.put('/usuarios/me/plano', data: {'plano': plano});
    return Map<String, dynamic>.from(response.data as Map);
  }
}
