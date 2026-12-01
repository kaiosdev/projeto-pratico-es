import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../src/services/auth_service.dart'; // Importação necessária para o AuthService
import 'home_screen.dart';
import 'onboarding_screen.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String email;

  const OtpVerificationScreen({super.key, required this.email});

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final TextEditingController _otpController = TextEditingController();
  int _secondsRemaining = 900; // RN04: 15 minutos
  Timer? _timer;
  bool _enviando = false;
  bool _verificando = false;

  static const Color kYellow = Color(0xFFF5B800);
  static const Color kDark = Color(0xFF1C1C1C);

  @override
  void initState() {
    super.initState();
    // Gera e envia o código assim que a tela aparece
    WidgetsBinding.instance.addPostFrameCallback((_) => _enviarCodigo());
  }

  /// Pede um código novo à API e reinicia a contagem regressiva.
  Future<void> _enviarCodigo() async {
    setState(() => _enviando = true);
    final resultado = await AuthService.enviarCodigo();
    if (!mounted) return;
    setState(() => _enviando = false);

    if (resultado.sucesso) {
      setState(() => _secondsRemaining = resultado.segundos);
      _startTimer();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Código enviado para o seu e-mail.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(resultado.mensagem ?? 'Erro ao enviar o código.'), backgroundColor: Colors.red),
      );
    }
  }

  void _startTimer() {
    _timer?.cancel(); // evita dois timers ao reenviar o código
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        if (_secondsRemaining > 0) {
          setState(() => _secondsRemaining--);
        } else {
          _timer?.cancel();
        }
      }
    });
  }

  // Reenviar: se o envio falhou, se o código expirou ou após 1 minuto
  // (a API recusa reenvios antes disso)
  bool get _podeReenviar =>
      !_enviando && (_timer == null || !_timer!.isActive || _secondsRemaining <= 840);

  String get _timerText {
    int minutes = _secondsRemaining ~/ 60;
    int seconds = _secondsRemaining % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> _verifyOtp() async {
    if (_otpController.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('O código deve ter 6 dígitos.'), backgroundColor: Colors.orange),
      );
      return;
    }

    // Código e prazo são conferidos pela API (POST /auth/verify-otp)
    setState(() => _verificando = true);
    final resultado = await AuthService.verificarCodigo(codigo: _otpController.text);
    if (!mounted) return;
    setState(() => _verificando = false);

    if (resultado.sucesso) {
      _timer?.cancel();
      // US-14: no primeiro acesso, mostra o onboarding guiado antes da Home.
      final mostrarOnboarding = await OnboardingGate.shouldShow();
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => mostrarOnboarding
              ? const OnboardingScreen()
              : const HomeScreen(),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(resultado.mensagemErro ?? 'Código de verificação inválido.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0A0),
      appBar: AppBar(
        title: const Text("Verificação", style: TextStyle(color: kDark)),
        backgroundColor: kYellow,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text("Enviamos um código para ${widget.email}", textAlign: TextAlign.center),
            const SizedBox(height: 20),
            
            TextField(
              controller: _otpController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 32, letterSpacing: 8, fontWeight: FontWeight.bold),
              decoration: const InputDecoration(hintText: "000000"),
            ),
            
            const SizedBox(height: 20),
            Text("Expira em: $_timerText", style: const TextStyle(fontWeight: FontWeight.bold)),
            
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: _secondsRemaining > 0 && !_verificando ? _verifyOtp : null,
              child: _verificando
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text("VALIDAR CÓDIGO"),
            ),

            // Liberado depois de 1 minuto (a API limita reenvios) ou quando expira
            TextButton(
              onPressed: _podeReenviar ? _enviarCodigo : null,
              child: Text(_enviando ? "Enviando..." : "Reenviar código"),
            ),
          ],
        ),
      ),
    );
  }
}