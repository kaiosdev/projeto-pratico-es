import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_config.dart';
import 'session_manager.dart';
import 'api_client.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthResult {
  final bool sucesso;
  final String? mensagemErro;
  final String? uid;

  const AuthResult({required this.sucesso, this.mensagemErro, this.uid});

  factory AuthResult.sucessoCom({String? uid}) => AuthResult(sucesso: true, uid: uid);
  factory AuthResult.erro(String mensagem) => AuthResult(sucesso: false, mensagemErro: mensagem);
}

class AuthService {
  // ATENÇÃO: login e cadastrar abaixo chamam /auth/login e /auth/cadastro,
  // rotas que o backend ainda NÃO possui (hoje só existem /auth/sync e
  // /auth/verify-otp). O app usa o fluxo Firebase via auth_provider.dart;
  // estes métodos ficam disponíveis para quando as rotas forem criadas.

  /// Realiza login e já salva a sessão localmente em caso de sucesso.
  static Future<AuthResult> login({
    required String email,
    required String senha,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'senha': senha}),
      );

      final body = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200) {
        // Salvando o JWT e os dados do usuário no dispositivo
        await SessionManager.salvarSessao(
          token: body['token'] ?? '', // Assumindo que sua API retorna um 'token'
          usuarioId: body['id'] ?? 0,
          usuarioNome: body['nome'] ?? 'Usuário',
        );
        return AuthResult.sucessoCom(uid: body['uid']?.toString());
      }

      return AuthResult.erro(body['mensagem'] ?? 'E-mail ou senha incorretos.');
    } catch (e) {
      debugPrint('🚨 ERRO REAL DA REDE: $e');
      return AuthResult.erro('Não foi possível conectar ao servidor. Verifique sua conexão.');
    }
  }

  /// Cria uma nova conta de usuário.
  static Future<AuthResult> cadastrar({
    required String nome,
    required String email,
    required String senha,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/auth/cadastro'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'nome': nome, 'email': email, 'senha': senha}),
      );

      final body = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200 || response.statusCode == 201) {
        return AuthResult.sucessoCom(uid: body['uid']?.toString());
      }

      return AuthResult.erro(body['mensagem'] ?? 'Não foi possível criar a conta.');
    } catch (_) {
      return AuthResult.erro('Não foi possível conectar ao servidor. Verifique sua conexão.');
    }
  }

  /// Pede à API um novo código de verificação (enviado para o e-mail da
  /// conta logada). Devolve quantos segundos o código vale.
  static Future<({bool sucesso, String? mensagem, int segundos})> enviarCodigo() async {
    try {
      final response = await criarDio().post('/auth/send-otp');
      final segundos = (response.data['expiraEmSegundos'] as num?)?.toInt() ?? 900;
      return (sucesso: true, mensagem: null, segundos: segundos);
    } catch (e) {
      debugPrint('Erro ao enviar OTP: $e');
      return (sucesso: false, mensagem: mensagemDeErro(e), segundos: 0);
    }
  }

  /// Verifica o código de confirmação enviado durante o cadastro (US-16).
  /// O e-mail é o do usuário logado (vem do token), por isso não é enviado.
  static Future<AuthResult> verificarCodigo({required String codigo}) async {
    try {
      await criarDio().post('/auth/verify-otp', data: {'codigo': codigo});
      return AuthResult.sucessoCom();
    } catch (e) {
      debugPrint('Erro ao verificar OTP: $e');
      return AuthResult.erro(mensagemDeErro(e));
    }
  }

  /// Login/cadastro via Google: autentica no Firebase e sincroniza o
  /// usuário com o backend (POST /auth/sync).
  static Future<AuthResult> loginComGoogle() async {
    try {
      // 1. Inicia o fluxo de login nativo do Google
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      
      if (googleUser == null) {
        return AuthResult.erro('Login com Google cancelado.'); 
      }

      // 2. Obtém os detalhes de autenticação
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // 3. Cria a credencial para o Firebase
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // 4. Autentica no Firebase
      final UserCredential userCredential = await FirebaseAuth.instance.signInWithCredential(credential);
      final User? user = userCredential.user;

      if (user == null) {
        return AuthResult.erro('Erro interno ao processar dados do Google.');
      }

      // 5. Pega o Token JWT do Firebase
      final String? tokenFirebase = await user.getIdToken();

      // 6. Sincroniza os dados do usuário com o backend Node.js
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/auth/sync'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $tokenFirebase'
        },
        body: jsonEncode({
          'nome': user.displayName ?? 'Usuário do Google',
        }),
      );

      final body = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200 || response.statusCode == 201) {
        await SessionManager.salvarSessao(
          token: tokenFirebase ?? '', 
          usuarioId: body['usuario']['id'] ?? 0,
          usuarioNome: body['usuario']['nome'] ?? user.displayName ?? 'Usuário',
        );
        return AuthResult.sucessoCom(uid: user.uid);
      }

      return AuthResult.erro(body['mensagem'] ?? 'Erro ao sincronizar com servidor.');

    } catch (e) {
      debugPrint('Erro no login com Google: $e');
      return AuthResult.erro('Não foi possível conectar ao Google. Verifique sua conexão.');
    }
  }
}