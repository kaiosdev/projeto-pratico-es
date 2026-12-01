// lib/src/services/notification_service.dart
//
// Lembrete diário local (RF25 / RN14) com flutter_local_notifications.
// Não precisa de internet nem de servidor: o próprio celular dispara a
// notificação no horário escolhido na tela de Notificações.
//
// Fuso horário: o agendamento é feito em UTC no instante equivalente ao
// horário local e repete todo dia no mesmo horário UTC. Como o Brasil não
// tem horário de verão desde 2019, o lembrete chega sempre no horário
// certo sem precisar de um pacote extra de fuso horário.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static bool _iniciado = false;

  static const int _idLembrete = 1;
  static const int _idTeste = 2;

  static const NotificationDetails _detalhes = NotificationDetails(
    android: AndroidNotificationDetails(
      'lembrete_diario',
      'Lembrete diário',
      channelDescription: 'Lembrete de autocuidado no horário escolhido',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  /// Chamar uma vez ao abrir o app (main.dart)
  static Future<void> inicializar() async {
    if (_iniciado) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      // A permissão no iOS é pedida só quando o usuário ativa as notificações
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ));
    _iniciado = true;
  }

  /// Pede a permissão do sistema (Android 13+ e iOS). Retorna se foi concedida.
  static Future<bool> pedirPermissao() async {
    await inicializar();
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      // null = Android antigo, que não pede permissão
      return await android?.requestNotificationsPermission() ?? true;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      return await ios?.requestPermissions(alert: true, badge: true, sound: true) ?? false;
    }
    return false;
  }

  /// Texto do lembrete conforme as categorias ligadas. Vazio = nada a lembrar.
  /// Público para poder ser testado.
  static String montarMensagem(Map<String, bool> categorias) {
    final partes = <String>[
      if (categorias['registro_emocional'] ?? false) 'registre como você está',
      if (categorias['meditacao'] ?? false) 'faça uma pausa para meditar',
      if (categorias['missoes'] ?? false) 'confira suas missões do dia',
    ];
    if (partes.isEmpty) return '';
    if (partes.length == 1) return 'Hora de se cuidar: ${partes.first}.';
    final ultima = partes.removeLast();
    return 'Hora de se cuidar: ${partes.join(', ')} e $ultima.';
  }

  /// Próximo instante (hoje ou amanhã) em que o relógio marca [horario].
  /// Público para poder ser testado.
  static DateTime proximoHorario(TimeOfDay horario, {DateTime? agora}) {
    final now = agora ?? DateTime.now();
    var quando = DateTime(now.year, now.month, now.day, horario.hour, horario.minute);
    if (!quando.isAfter(now)) quando = quando.add(const Duration(days: 1));
    return quando;
  }

  /// Agenda (ou cancela) o lembrete diário de acordo com as preferências.
  static Future<void> atualizarLembrete({
    required bool ativo,
    required TimeOfDay horario,
    required Map<String, bool> categorias,
  }) async {
    try {
      await inicializar();
      await _plugin.cancel(_idLembrete);

      final mensagem = montarMensagem(categorias);
      if (!ativo || mensagem.isEmpty) return;

      final quando = tz.TZDateTime.from(proximoHorario(horario), tz.UTC);
      await _plugin.zonedSchedule(
        _idLembrete,
        'SlowDown 🌿',
        mensagem,
        quando,
        _detalhes,
        // inexato: não exige a permissão de "alarmes exatos" do Android
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time, // repete todo dia
      );
    } catch (e) {
      debugPrint('Erro ao agendar lembrete: $e');
    }
  }

  /// Mostra uma notificação na hora (botão "Testar" da tela)
  static Future<void> enviarTeste() async {
    await inicializar();
    await _plugin.show(
      _idTeste,
      'SlowDown 🌿',
      'Assim vai chegar o seu lembrete diário.',
      _detalhes,
    );
  }
}
