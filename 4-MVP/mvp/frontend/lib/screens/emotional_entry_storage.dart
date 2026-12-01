import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart' show DioException;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../src/repositories/humor_repository.dart';
import '../src/services/session_manager.dart';

// ─── Modelo compartilhado de Registro Emocional ────────────────────────────
//
// Offline-first: o registro é salvo primeiro no aparelho (SharedPreferences),
// então funciona sem internet (RNF07). Quando o usuário está logado e há
// conexão, os registros são enviados para a API (POST /humor) e o histórico
// do servidor (GET /humor) é mesclado ao local — assim os dados voltam ao
// trocar de aparelho. Registros que não puderam ser enviados ficam numa
// lista de pendentes e são reenviados na próxima sincronização.
//
// É usado por emotional_record_screen.dart (salvar), emotional_history_screen.dart
// (listar/limpar), emotional_thermometer_screen.dart, report_screen.dart e
// social_screen.dart. As telas não precisam saber de onde vêm os dados.
//
// Escala de humor utilizada: 1 a 10.

class EmotionalEntry {
  final String id;
  final DateTime date;
  final String emoji;
  final String label;
  final int escala; // 1-10
  final String colorHex;
  final String nota;

  EmotionalEntry({
    required this.id,
    required this.date,
    required this.emoji,
    required this.label,
    required this.escala,
    required this.colorHex,
    required this.nota,
  });

  Color get color => Color(int.parse(colorHex.replaceFirst('#', '0xFF')));

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'emoji': emoji,
        'label': label,
        'escala': escala,
        'colorHex': colorHex,
        'nota': nota,
      };

  static EmotionalEntry fromJson(Map<String, dynamic> json) => EmotionalEntry(
        id: json['id'],
        date: DateTime.parse(json['date']).toLocal(),
        emoji: json['emoji'] ?? '',
        label: json['label'] ?? 'Registro',
        escala: (json['escala'] as num).toInt(),
        colorHex: json['colorHex'] ?? '#808080',
        nota: json['nota'] ?? '',
      );

  /// Formata a data de forma amigável para exibição ('Hoje', 'Ontem',
  /// '2 dias atrás'...).
  String get relativeDateLabel {
    final now = DateTime.now();
    final diff = DateTime(now.year, now.month, now.day)
        .difference(DateTime(date.year, date.month, date.day))
        .inDays;
    if (diff == 0) return 'Hoje';
    if (diff == 1) return 'Ontem';
    if (diff > 1) return '$diff dias atrás';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
  }
}

class EmotionalEntryStorage {
  static const _key = 'emotional_entries_v1';
  static const _pendentesKey = 'emotional_entries_pendentes_v1';
  static const _limparServidorKey = 'emotional_entries_limpar_servidor_v1';

  // Tempo máximo que uma tela espera pela API antes de mostrar só os dados
  // locais (sem internet o Dio levaria até 10 s para desistir).
  static const _esperaMaxima = Duration(seconds: 3);

  static HumorRepository? _api;
  static HumorRepository get _repo => _api ??= HumorRepository();

  /// Permite trocar a API por uma falsa nos testes.
  @visibleForTesting
  static set api(HumorRepository repo) => _api = repo;

  static Future<bool> _logado() async => (await SessionManager.obterToken()) != null;

  /// Ids dos registros que ainda não chegaram ao servidor (só no celular).
  /// Usado pelo Histórico para mostrar o ícone de nuvem de cada registro.
  static Future<Set<String>> idsPendentes() async => (await _lerPendentes()).toSet();

  /// Lista os registros (mais recente primeiro). Se estiver logado, tenta
  /// sincronizar com a API antes; se a API não responder a tempo, devolve
  /// o que está no aparelho.
  static Future<List<EmotionalEntry>> loadAll() async {
    if (await _logado()) {
      try {
        await sincronizar().timeout(_esperaMaxima);
      } catch (_) {
        // Sem conexão ou API lenta: segue com os dados locais
      }
    }
    return _lerLocal();
  }

  static Future<void> add(EmotionalEntry entry) async {
    final entries = await _lerLocal();
    entries.add(entry);
    await _saveAll(entries);

    final pendentes = await _lerPendentes();
    pendentes.add(entry.id);
    await _salvarPendentes(pendentes);

    // Envia em segundo plano: a tela não fica esperando a rede
    if (await _logado()) unawaited(_enviarPendentes().catchError((_) {}));
  }

  /// Apaga o histórico no aparelho e no servidor. Se estiver sem conexão,
  /// a exclusão no servidor fica marcada e é feita na próxima sincronização.
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    await prefs.remove(_pendentesKey);
    await prefs.setBool(_limparServidorKey, true);
    if (await _logado()) {
      try {
        await sincronizar().timeout(_esperaMaxima);
      } catch (_) {}
    }
  }

  /// Usado no logout: tenta enviar o que falta e remove os registros do
  /// aparelho (eles continuam salvos no servidor).
  static Future<void> limparDoAparelho() async {
    try {
      await _enviarPendentes().timeout(_esperaMaxima);
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    await prefs.remove(_pendentesKey);
    await prefs.remove(_limparServidorKey);
  }

  /// Envia os pendentes e traz do servidor os registros que faltam no aparelho.
  static Future<void> sincronizar() async {
    await _enviarPendentes();

    final remotos = await _repo.listar();
    final locais = await _lerLocal();
    final idsLocais = locais.map((e) => e.id).toSet();
    var mudou = false;
    for (final json in remotos) {
      if (!idsLocais.contains(json['id'])) {
        locais.add(EmotionalEntry.fromJson(json));
        mudou = true;
      }
    }
    if (mudou) await _saveAll(locais);
  }

  static Future<void> _enviarPendentes() async {
    final prefs = await SharedPreferences.getInstance();

    if (prefs.getBool(_limparServidorKey) ?? false) {
      await _repo.apagarTodos();
      await prefs.remove(_limparServidorKey);
    }

    final pendentes = await _lerPendentes();
    if (pendentes.isEmpty) return;

    final porId = {for (final e in await _lerLocal()) e.id: e};
    final restantes = <String>[];
    for (var i = 0; i < pendentes.length; i++) {
      final entry = porId[pendentes[i]];
      if (entry == null) continue; // registro já apagado
      try {
        await _repo.enviar(entry.toJson());
      } on DioException catch (e) {
        // 400 = dado inválido: reenviar não adianta, então descarta.
        // Outros erros (rede, 401, 500): guarda este e os próximos.
        if (e.response?.statusCode == 400) continue;
        restantes.addAll(pendentes.sublist(i));
        break;
      }
    }
    await _salvarPendentes(restantes);
  }

  static Future<List<EmotionalEntry>> _lerLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List;
    final entries = decoded
        .map((e) => EmotionalEntry.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    entries.sort((a, b) => b.date.compareTo(a.date)); // mais recente primeiro
    return entries;
  }

  static Future<void> _saveAll(List<EmotionalEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(entries.map((e) => e.toJson()).toList()),
    );
  }

  static Future<List<String>> _lerPendentes() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_pendentesKey) ?? <String>[];
  }

  static Future<void> _salvarPendentes(List<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_pendentesKey, ids);
  }
}
