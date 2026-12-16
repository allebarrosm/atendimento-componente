import 'dart:async';
import 'dart:convert';

import 'package:atendimento/data.dart';

/// API em memória para os testes de repositório e de store.
class FakeApi implements AtendimentoApi {
  FakeApi({
    this.pages = const [],
    this.statistics = const <String, dynamic>{},
    this.failStatistics = false,
    this.failAtendimentos = false,
    this.failUpdate = false,
    this.atendimentosGate,
    this.statisticsGate,
    this.pageGates = const <int, Completer<void>>{},
  });

  final List<List<Map<String, dynamic>>> pages;
  final Map<String, dynamic> statistics;
  final bool failStatistics;
  final bool failAtendimentos;
  final bool failUpdate;

  /// Segura a resposta de `GetAtendimentos` até ser completado.
  final Completer<void>? atendimentosGate;

  /// Segura a resposta de `Estatisticas` até ser completado.
  final Completer<void>? statisticsGate;

  /// Segura a resposta de uma página específica de `GetAtendimentos`.
  final Map<int, Completer<void>> pageGates;

  final List<Map<String, String>> updates = [];
  final List<Map<String, String>> atendimentoParamsHistory = [];
  int atendimentoCalls = 0;

  Map<String, String>? lastAtendimentoParams;
  Map<String, String>? lastStatisticsParams;

  @override
  Future<AtendimentoResponse> getAtendimentos(
    Map<String, String> params,
  ) async {
    atendimentoCalls++;
    lastAtendimentoParams = params;
    atendimentoParamsHistory.add(Map<String, String>.of(params));
    if (atendimentosGate != null) await atendimentosGate!.future;
    if (failAtendimentos) {
      return const AtendimentoResponse.failure('falha de rede');
    }

    final page = int.parse(params['numberPage'] ?? params['page'] ?? '0');
    final pageGate = pageGates[page];
    if (pageGate != null) await pageGate.future;
    final values = page < pages.length ? pages[page] : const [];
    return AtendimentoResponse.ok(jsonEncode(<String, dynamic>{
      'd': {'results': values},
    }));
  }

  @override
  Future<AtendimentoResponse> getStatistics(Map<String, String> params) async {
    lastStatisticsParams = params;
    if (statisticsGate != null) await statisticsGate!.future;
    if (failStatistics) {
      return const AtendimentoResponse.failure('sem estatísticas');
    }
    return AtendimentoResponse.ok(jsonEncode(statistics));
  }

  @override
  Future<AtendimentoResponse> updateClientCoordinate(
    Map<String, String> params,
  ) async {
    if (failUpdate) {
      return const AtendimentoResponse.failure('não salvou');
    }
    updates.add(params);
    return const AtendimentoResponse.ok('{}');
  }
}
