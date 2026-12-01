// test/rn09_rn11_pet_gamificacao_test.dart
//
// Testes de unidade das regras de gamificação (RN09, RN10) e do pet (RN11).
// Rodar com: flutter test test/rn09_rn11_pet_gamificacao_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:slowdown/screens/missions_screen.dart';
import 'package:slowdown/screens/pet_screen.dart';

void main() {
  final hoje = DateTime(2026, 12, 1, 10);
  final ontem = DateTime(2026, 11, 30, 10);
  final anteontem = DateTime(2026, 11, 29, 10);

  group('RN09 · Missões, XP, nível e sequência', () {
    test('[CT01] As missões valem entre 15 e 25 XP', () {
      for (final m in GamificationStatus().missions) {
        expect(m.xpReward, inInclusiveRange(15, 25), reason: m.id);
      }
    });

    test('[CT02] Concluir missão soma o XP dela', () {
      final s = GamificationStatus();
      final xpMissao = s.missions.first.xpReward;
      s.completeMission(s.missions.first.id, agora: hoje);
      expect(s.xp, xpMissao);
      expect(s.totalMissionsCompleted, 1);
    });

    test('[CT03] A mesma missão não soma duas vezes no mesmo dia', () {
      final s = GamificationStatus();
      final id = s.missions.first.id;
      s.completeMission(id, agora: hoje);
      final xpDepois = s.xp;
      s.completeMission(id, agora: hoje);
      expect(s.xp, xpDepois);
      expect(s.totalMissionsCompleted, 1);
    });

    test('[CT04] Nível = ⌊XP / 100⌋ + 1', () {
      expect(GamificationStatus(xp: 0).level, 1);
      expect(GamificationStatus(xp: 99).level, 1);
      expect(GamificationStatus(xp: 100).level, 2);
      expect(GamificationStatus(xp: 450).level, 5);
    });

    test('[CT05] Primeira conclusão inicia a sequência em 1', () {
      final s = GamificationStatus();
      s.completeMission(s.missions.first.id, agora: hoje);
      expect(s.streakDays, 1);
    });

    test('[CT06] Dia seguido aumenta a sequência', () {
      final s = GamificationStatus(streakDays: 2, lastCompletionDate: ontem);
      s.completeMission(s.missions.first.id, agora: hoje);
      expect(s.streakDays, 3);
    });

    test('[CT07] Duas missões no mesmo dia não aumentam a sequência', () {
      final s = GamificationStatus(streakDays: 2, lastCompletionDate: ontem);
      s.completeMission(s.missions[0].id, agora: hoje);
      s.completeMission(s.missions[1].id, agora: hoje);
      expect(s.streakDays, 3);
    });

    test('[CT08] Pular um dia volta a sequência para 1', () {
      final s = GamificationStatus(streakDays: 5, lastCompletionDate: anteontem);
      s.completeMission(s.missions.first.id, agora: hoje);
      expect(s.streakDays, 1);
    });

    test('[CT09] Na virada do dia as missões reiniciam', () {
      final s = GamificationStatus(lastCompletionDate: ontem);
      for (final m in s.missions) {
        m.completed = true;
      }
      s.resetDailyMissionsIfNeeded(agora: hoje);
      expect(s.missions.every((m) => !m.completed), isTrue);
    });

    test('[CT10] No mesmo dia as missões concluídas continuam marcadas', () {
      final s = GamificationStatus(lastCompletionDate: hoje);
      s.missions.first.completed = true;
      s.resetDailyMissionsIfNeeded(agora: hoje.add(const Duration(hours: 5)));
      expect(s.missions.first.completed, isTrue);
    });
  });

  group('RN10 · Emblemas', () {
    test('[CT11] Primeira missão desbloqueia "first_mission"', () {
      final s = GamificationStatus();
      final novos = s.completeMission(s.missions.first.id, agora: hoje);
      expect(novos, contains('first_mission'));
    });

    test('[CT12] Sequência de 3 dias desbloqueia "streak_3"', () {
      final s = GamificationStatus(streakDays: 2, lastCompletionDate: ontem);
      final novos = s.completeMission(s.missions.first.id, agora: hoje);
      expect(novos, contains('streak_3'));
      expect(novos, isNot(contains('streak_7')));
    });

    test('[CT13] 10 missões cumpridas desbloqueia "ten_missions"', () {
      final s = GamificationStatus(totalMissionsCompleted: 9, lastCompletionDate: hoje);
      final novos = s.completeMission(s.missions.first.id, agora: hoje);
      expect(novos, contains('ten_missions'));
    });

    test('[CT14] Nível 5 desbloqueia "level_5"', () {
      final s = GamificationStatus(xp: 390, lastCompletionDate: hoje);
      final novos = s.completeMission('sono', agora: hoje); // +25 XP → 415
      expect(s.level, 5);
      expect(novos, contains('level_5'));
    });

    test('[CT15] Emblema já ganho não aparece de novo como novo', () {
      final s = GamificationStatus(unlockedBadgeIds: {'first_mission'});
      final novos = s.completeMission(s.missions.first.id, agora: hoje);
      expect(novos, isNot(contains('first_mission')));
    });

    test('[CT16] O catálogo tem os 5 emblemas da documentação', () {
      expect(kBadgeCatalog.map((b) => b.id).toSet(),
          {'first_mission', 'ten_missions', 'streak_3', 'streak_7', 'level_5'});
    });
  });

  group('RN11 · Pet virtual', () {
    test('[CT17] Status caem a cada ciclo (−3, −2, −1,5)', () {
      final p = PetStatus(hunger: 50, happiness: 50, energy: 50);
      p.decair();
      expect(p.hunger, 47);
      expect(p.happiness, 48);
      expect(p.energy, 48.5);
    });

    test('[CT18] Status nunca ficam abaixo de 0', () {
      final p = PetStatus(hunger: 1, happiness: 1, energy: 1);
      p.decair();
      expect(p.hunger, 0);
      expect(p.happiness, 0);
      expect(p.energy, 0);
    });

    test('[CT19] Alimentar: +20 fome e +5 felicidade', () {
      final p = PetStatus(hunger: 50, happiness: 50, energy: 50);
      expect(p.alimentar(), isTrue);
      expect(p.hunger, 70);
      expect(p.happiness, 55);
    });

    test('[CT20] Alimentar não passa de 100', () {
      final p = PetStatus(hunger: 90, happiness: 98);
      p.alimentar();
      expect(p.hunger, 100);
      expect(p.happiness, 100);
    });

    test('[CT21] Alimentar bloqueado com fome = 100', () {
      final p = PetStatus(hunger: 100, happiness: 50);
      expect(p.alimentar(), isFalse);
      expect(p.happiness, 50);
    });

    test('[CT22] Descansar: +25 energia; bloqueado com energia = 100', () {
      final p = PetStatus(energy: 50);
      expect(p.descansar(), isTrue);
      expect(p.energy, 75);
      final cheio = PetStatus(energy: 100);
      expect(cheio.descansar(), isFalse);
    });

    test('[CT23] Brincar exige energia ≥ 10 (valor limite)', () {
      expect(PetStatus(energy: 9.9).podeBrincar, isFalse);
      expect(PetStatus(energy: 10).podeBrincar, isTrue);
    });

    test('[CT24] Resultado do jogo soma felicidade e desconta energia e fome', () {
      final p = PetStatus(hunger: 50, happiness: 50, energy: 50);
      p.aplicarResultadoJogo(felicidade: 30, custoEnergia: 15, custoFome: 10);
      expect(p.happiness, 80);
      expect(p.energy, 35);
      expect(p.hunger, 40);
    });

    test('[CT25] Humor: média ≥ 70 feliz, ≥ 40 neutro, abaixo triste', () {
      expect(PetStatus(hunger: 70, happiness: 70, energy: 70).mood, 'happy');
      expect(PetStatus(hunger: 40, happiness: 40, energy: 40).mood, 'neutral');
      expect(PetStatus(hunger: 39, happiness: 40, energy: 40).mood, 'sad');
    });
  });
}
