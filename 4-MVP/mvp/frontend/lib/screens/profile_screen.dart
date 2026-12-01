import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../src/repositories/usuario_repository.dart';
import '../src/services/session_manager.dart';
import 'premium_screen.dart';
import 'profile_setup_screen.dart';

// ─── Tela de Perfil (RF27) ───────────────────────────────────────────────────
//
// Mostra os dados do usuário logado: primeiro o que está no aparelho
// (sessão, Firebase, onboarding e cópia do plano), depois atualiza com
// GET /usuarios/me (nome, e-mail, plano e data de cadastro no MySQL).

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color kYellow = Color(0xFFF5B800);
  static const Color kDark = Color(0xFF1C1C1C);
  static const Color kBgTop = Color(0xFFF5F0A0);
  static const Color kBgBottom = Color(0xFFE8E4A0);

  String _name = '';
  String _email = '';
  String? _fotoUrl;
  String _apelido = '';
  String _objetivo = '';
  DateTime? _membroDesde;
  PremiumStatus _premium = PremiumStatus();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    // 1. Dados do aparelho (aparecem na hora, mesmo sem internet)
    final nomeSessao = await SessionManager.obterNomeUsuario();
    final perfilLocal = await ProfileSetupData.load();
    final premium = await PremiumStatus.load();
    User? user;
    try {
      user = FirebaseAuth.instance.currentUser;
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _name = nomeSessao ?? user?.displayName ?? '';
      _email = user?.email ?? '';
      _fotoUrl = user?.photoURL;
      _apelido = perfilLocal.apelido;
      _objetivo = ProfileSetupData.rotuloObjetivo(perfilLocal.objetivo);
      _premium = premium;
    });

    // 2. Dados do servidor
    try {
      final perfil = await UsuarioRepository().obterPerfil().timeout(const Duration(seconds: 5));
      final usuario = Map<String, dynamic>.from(perfil['usuario'] as Map);
      final assinatura = perfil['assinatura'] == null
          ? null
          : Map<String, dynamic>.from(perfil['assinatura'] as Map);
      final premiumServidor = PremiumStatus.fromApi(assinatura);
      await premiumServidor.save();
      if (!mounted) return;
      setState(() {
        _name = (usuario['nome'] as String?) ?? _name;
        _email = (usuario['email'] as String?) ?? _email;
        _membroDesde = DateTime.tryParse('${usuario['criado_em']}')?.toLocal();
        _premium = premiumServidor;
      });
    } catch (_) {
      // sem conexão: fica com os dados do aparelho
    }
  }

  Future<void> _abrir(Widget tela) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => tela));
    _loadData(); // o plano ou o apelido podem ter mudado
  }

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    final temFoto = _fotoUrl != null && _fotoUrl!.isNotEmpty;
    return Scaffold(
      body: Column(
        children: [
          // ── AppBar ──────────────────────────────────────────────────
          Container(
            color: kYellow,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).maybePop(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: Colors.white24,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.reply_rounded,
                            color: Colors.white, size: 22),
                      ),
                    ),
                    _SlowDownLogo(size: 28),
                    const Icon(Icons.menu_rounded,
                        color: Colors.white, size: 28),
                  ],
                ),
              ),
            ),
          ),

          // ── Corpo ────────────────────────────────────────────────────
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [kBgTop, kBgBottom],
                ),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Avatar + badge verificado ──────────────────────
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 110,
                          height: 110,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: kDark, width: 3),
                            color: Colors.grey.shade300,
                          ),
                          child: ClipOval(
                            // Foto da conta Google, quando houver
                            child: temFoto
                                ? Image.network(
                                    _fotoUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Icon(Icons.person,
                                        size: 70, color: Colors.grey.shade500),
                                  )
                                : Icon(
                                    Icons.person,
                                    size: 70,
                                    color: Colors.grey.shade500,
                                  ),
                          ),
                        ),
                        if (_premium.isPremium)
                        Positioned(
                          bottom: 4,
                          right: 4,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: const BoxDecoration(
                              color: Color(0xFF1877F2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.verified,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // ── Nome ──────────────────────────────────────────
                    Text(
                      _name.isEmpty ? 'USUÁRIO' : _name.toUpperCase(),
                      style: const TextStyle(
                        color: kDark,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),

                    const SizedBox(height: 4),

                    // ── Plano ─────────────────────────────────────────
                    Text(
                      _premium.isPremium ? 'USUÁRIO PREMIUM' : 'PLANO PADRÃO',
                      style: TextStyle(
                        color: kDark.withOpacity(0.7),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),

                    const SizedBox(height: 28),

                    // ── Dados do perfil ───────────────────────────────
                    if (_apelido.isNotEmpty) ...[
                      _ProfileInfo(label: 'APELIDO', value: _apelido),
                      const SizedBox(height: 10),
                    ],
                    if (_objetivo.isNotEmpty) ...[
                      _ProfileInfo(label: 'OBJETIVO', value: _objetivo),
                      const SizedBox(height: 10),
                    ],
                    _ProfileInfo(label: 'E-MAIL', value: _email.isEmpty ? '-' : _email),
                    if (_membroDesde != null) ...[
                      const SizedBox(height: 10),
                      _ProfileInfo(label: 'MEMBRO DESDE', value: _formatDate(_membroDesde!)),
                    ],

                    // ── Premium ───────────────────────────────────────
                    if (_premium.isPremium) ...[
                      const SizedBox(height: 28),
                      Text(
                        'PREMIUM ATIVO DESDE:',
                        style: TextStyle(
                          color: kDark.withOpacity(0.75),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _premium.subscribedAt != null
                            ? '${_formatDate(_premium.subscribedAt!)} · ${_premium.daysLeft} dias restantes'
                            : '-',
                        style: const TextStyle(
                          color: kDark,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],

                    const SizedBox(height: 40),

                    // ── Botão editar perfil ───────────────────────────
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () => _abrir(const ProfileSetupScreen(editando: true)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kYellow,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(50),
                          ),
                        ),
                        child: const Text(
                          'EDITAR PERFIL',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // ── Botão Premium ─────────────────────────────────
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: () => _abrir(const PremiumScreen()),
                        icon: const Icon(Icons.workspace_premium_rounded,
                            color: Color(0xFFD4A017)),
                        label: Text(
                          _premium.isPremium ? 'MEU PLANO PREMIUM' : 'SEJA PREMIUM',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2,
                            color: kDark,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                              color: Color(0xFFD4A017), width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(50),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Widget: Linha de informação ──────────────────────────────────────────────

class _ProfileInfo extends StatelessWidget {
  final String label;
  final String value;

  static const Color kDark = Color(0xFF1C1C1C);

  const _ProfileInfo({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(
          color: kDark,
          fontSize: 14,
          fontWeight: FontWeight.w700,
          height: 1.4,
        ),
        children: [
          TextSpan(text: '$label: '),
          TextSpan(
            text: value,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

// ─── Widget: Logo SlowDown ────────────────────────────────────────────────────

class _SlowDownLogo extends StatelessWidget {
  final double size;
  const _SlowDownLogo({required this.size});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: size * 0.14,
            vertical: size * 0.08,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFF1C1C1C),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            'SLOW',
            style: TextStyle(
              color: const Color(0xFFF5B800),
              fontSize: size * 0.45,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
              height: 1,
            ),
          ),
        ),
        SizedBox(width: size * 0.08),
        Text(
          'DOWN',
          style: TextStyle(
            color: const Color(0xFF1C1C1C),
            fontSize: size * 0.72,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
            height: 1,
          ),
        ),
      ],
    );
  }
}
