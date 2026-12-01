import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'api_config.dart';
import 'session_manager.dart';

/// Cria o cliente HTTP da API já com o token do Firebase em toda chamada.
/// Usado pelo dioProvider (Riverpod) e por classes estáticas, como o
/// EmotionalEntryStorage, que não têm acesso ao `ref`.
Dio criarDio() {
  final dio = Dio(BaseOptions(
    baseUrl: ApiConfig.baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  ));

  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) async {
      final token = await _tokenAtual();
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
      return handler.next(options);
    },
  ));

  return dio;
}

/// O ID token do Firebase expira em 1 hora. Pegamos sempre o token do
/// usuário logado (o Firebase renova sozinho quando está perto de vencer)
/// e guardamos na sessão. Se o Firebase não estiver disponível (ex.: em
/// testes), usa o token salvo.
Future<String?> _tokenAtual() async {
  try {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final token = await user.getIdToken();
      if (token != null) {
        await SessionManager.atualizarToken(token);
        return token;
      }
    }
  } catch (_) {
    // Firebase não inicializado: segue com o token salvo
  }
  return SessionManager.obterToken();
}

final dioProvider = Provider<Dio>((ref) => criarDio());

/// Extrai a mensagem de erro que a API manda em { "mensagem": "..." }.
String mensagemDeErro(Object erro, {String padrao = 'Não foi possível conectar ao servidor. Verifique sua conexão.'}) {
  if (erro is DioException) {
    final data = erro.response?.data;
    if (data is Map && data['mensagem'] is String) return data['mensagem'] as String;
  }
  return padrao;
}
