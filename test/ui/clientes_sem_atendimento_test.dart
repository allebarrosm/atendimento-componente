import 'package:atendimento/atendimento.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/clientes_sem_atendimento.dart';
import '../support/fake_api.dart';

/// Testes com o retorno real de clientes sem atendimento (22 clientes
/// repetidos em 25 dias = 550 linhas, todos `NaoVisitadoSemAgenda`), agora
/// devolvido pelo novo endpoint `GetAtendimentos`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final inicio = DateTime(2026, 11, 1);
  final fim = DateTime(2026, 11, 25);

  FakeApi buildApi({List<List<Map<String, dynamic>>>? pages}) => FakeApi(
        pages: pages ?? [clientesSemAtendimentoJson()],
        statistics: const <String, dynamic>{'TotalGeral': 0},
      );

  // Uma página por vez: estes testes conferem a sequência exata de pedidos.
  AtendimentoStore buildStore(FakeApi api) => AtendimentoStore(
        repository: AtendimentoRepository(api),
        parallelPages: 1,
      );

  test('a fixture tem as 550 linhas e as coordenadas com espaço no fim', () {
    final rows = clientesSemAtendimentoJson();

    expect(rows, hasLength(550));
    expect(
      rows.map((row) => row['CodPessoa']).toSet(),
      hasLength(22),
    );
    expect(rows.first['LatitudeCliente'], endsWith(' '));
    expect(rows.every((row) => row['ModalidadeAtendimento'] == null), isTrue);
    expect(rows.every((row) => row['LatitudeAtendimento'] == null), isTrue);
  });

  test('o repositório mantém as 550 linhas com coordenada do cliente',
      () async {
    final api = buildApi();
    final repository = AtendimentoRepository(api);

    final result = await repository.fetchPage(
      query: AtendimentoQuery(startDate: inicio, endDate: fim),
      page: 0,
    );

    expect(result.isSuccess, isTrue);
    expect(result.value!.services, hasLength(550));
    expect(
      result.value!.services
          .every((atendimento) => atendimento.hasValidClientCoord),
      isTrue,
      reason: 'a coordenada vem com espaços no fim da string',
    );
    expect(
      result.value!.services
          .every((atendimento) => atendimento.hasValidServiceCoord),
      isFalse,
    );
  });

  group('"Todos os clientes" (padrão)', () {
    late FakeApi api;
    late AtendimentoStore store;

    setUp(() async {
      api = buildApi();
      store = buildStore(api);
      await store.load(start: inicio, end: fim);
    });

    test('chama só o novo endpoint GetAtendimentos', () {
      expect(api.atendimentoCalls, 2, reason: 'página 0 + página vazia');
      expect(store.atendimento, AtendimentoFiltro.todosClientes);
      expect(api.lastAtendimentoParams!['atendimento'], '0');
    });

    test('"cliente sem agenda" nasce desmarcado e nada dessas linhas é plotado',
        () {
      expect(store.filter.showServices, isFalse);
      expect(store.clients, hasLength(550));
      expect(store.services, isEmpty);
      expect(store.rows, isEmpty);
      expect(store.markers, isEmpty);
    });

    test('com o interruptor ligado, as 550 linhas aparecem', () async {
      await store.setFilterSwitch(3, true);

      expect(store.filter.showServices, isTrue);
      expect(store.services, hasLength(550));
      expect(store.rows, hasLength(550));
    });

    test('plota um pino por cliente (22), não um por dia', () async {
      await store.setFilterSwitch(3, true);

      expect(store.markers, hasLength(22));

      final codigos = clientesSemAtendimento.map((c) => c.codePerson).toSet();
      final pinos = store.markers
          .map((marker) => marker.markerId.value.split('_').last)
          .toSet();
      expect(pinos, codigos);
    });

    test('grade lista 25 dias por cliente, com as datas certas', () async {
      await store.setFilterSwitch(3, true);

      final porCliente = <String, int>{};
      for (final atendimento in store.rows) {
        porCliente.update(
          atendimento.codePerson,
          (value) => value + 1,
          ifAbsent: () => 1,
        );
      }

      expect(porCliente, hasLength(22));
      expect(porCliente.values.every((dias) => dias == 25), isTrue);
      expect(
        store.rows.map((a) => a.startDate).toSet(),
        hasLength(25),
      );
    });

    test('desligar volta a esconder tudo, sem perder os dados', () async {
      await store.setFilterSwitch(3, true);
      await store.setFilterSwitch(3, false);

      expect(store.services, isEmpty);
      expect(store.rows, isEmpty);
      expect(store.markers, isEmpty);
      expect(store.clients, hasLength(550));
    });
  });

  group('"Clientes não atendidos"', () {
    test('liga o interruptor e mostra as 550 linhas', () async {
      final api = buildApi();
      final store = buildStore(api);

      await store.load(
        start: inicio,
        end: fim,
        atendimentoFilter: AtendimentoFiltro.clientesNaoAtendidos,
      );

      expect(api.lastAtendimentoParams!['atendimento'], '2');
      expect(store.clients, hasLength(550));
      expect(store.rows, hasLength(550));
      expect(store.markers, hasLength(22));
      expect(store.filter.showServices, isTrue);
    });

    test('trocar para outro filtro desmarca o interruptor', () async {
      final api = buildApi();
      final store = buildStore(api);

      await store.load(
        start: inicio,
        end: fim,
        atendimentoFilter: AtendimentoFiltro.clientesNaoAtendidos,
      );
      expect(store.filter.showServices, isTrue);

      await store.load(
        start: inicio,
        end: fim,
        atendimentoFilter: AtendimentoFiltro.todosClientes,
      );

      expect(store.filter.showServices, isFalse);
      expect(store.rows, isEmpty);
      expect(store.markers, isEmpty);
      expect(store.clients, hasLength(550), reason: 'os dados continuam lá');
    });
  });

  group('paginação do novo endpoint', () {
    test('incrementa a página até retornar uma página vazia', () async {
      final rows = clientesSemAtendimentoJson();
      final pages = <List<Map<String, dynamic>>>[
        for (var i = 0; i < rows.length; i += 100)
          rows.sublist(i, (i + 100).clamp(0, rows.length)),
      ];
      final api = buildApi(pages: pages);
      final store = AtendimentoStore(
        repository: AtendimentoRepository(api, maxPagesPerLoad: 20),
        parallelPages: 1,
      );

      await store.load(start: inicio, end: fim);

      expect(api.atendimentoCalls, pages.length + 1);
      expect(
        api.atendimentoParamsHistory.map((params) => params['numberPage']),
        [for (var i = 1; i <= pages.length + 1; i++) '$i'],
      );
      expect(store.clients, hasLength(550));
    });
  });
}
