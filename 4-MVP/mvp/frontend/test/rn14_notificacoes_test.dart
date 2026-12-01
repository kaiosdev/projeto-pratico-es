// test/rn14_notificacoes_test.dart
//
// Testes de unidade do lembrete diário (RF25 / RN14).
// Rodar com: flutter test test/rn14_notificacoes_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slowdown/screens/notifications_screen.dart';
import 'package:slowdown/src/services/notification_service.dart';

void main() {
  group('RN14 · Padrões das notificações', () {
    test('[CT01] Lembrete padrão às 20:00', () {
      final s = NotificationSettings();
      expect(s.reminderTime, const TimeOfDay(hour: 20, minute: 0));
    });

    test('[CT02] Categorias padrão: social desligada, demais ligadas', () {
      final c = NotificationSettings().categories;
      expect(c['social'], isFalse);
      expect(c['meditacao'], isTrue);
      expect(c['registro_emocional'], isTrue);
      expect(c['missoes'], isTrue);
      expect(c['premium'], isTrue);
    });
  });

  group('Lembrete diário · horário', () {
    test('[CT03] Antes do horário → agenda para hoje', () {
      final agora = DateTime(2026, 12, 1, 18, 0);
      final quando = NotificationService.proximoHorario(
          const TimeOfDay(hour: 20, minute: 0), agora: agora);
      expect(quando, DateTime(2026, 12, 1, 20, 0));
    });

    test('[CT04] Depois do horário → agenda para amanhã', () {
      final agora = DateTime(2026, 12, 1, 21, 0);
      final quando = NotificationService.proximoHorario(
          const TimeOfDay(hour: 20, minute: 0), agora: agora);
      expect(quando, DateTime(2026, 12, 2, 20, 0));
    });

    test('[CT05] Exatamente no horário → agenda para amanhã', () {
      final agora = DateTime(2026, 12, 31, 20, 0);
      final quando = NotificationService.proximoHorario(
          const TimeOfDay(hour: 20, minute: 0), agora: agora);
      expect(quando, DateTime(2027, 1, 1, 20, 0));
    });
  });

  group('Lembrete diário · mensagem', () {
    test('[CT06] Sem categorias de lembrete → não agenda (mensagem vazia)', () {
      expect(NotificationService.montarMensagem({'social': true, 'premium': true}), '');
    });

    test('[CT07] Uma categoria', () {
      expect(NotificationService.montarMensagem({'meditacao': true}),
          'Hora de se cuidar: faça uma pausa para meditar.');
    });

    test('[CT08] Três categorias', () {
      expect(
        NotificationService.montarMensagem(
            {'registro_emocional': true, 'meditacao': true, 'missoes': true}),
        'Hora de se cuidar: registre como você está, faça uma pausa para meditar '
        'e confira suas missões do dia.',
      );
    });
  });
}
