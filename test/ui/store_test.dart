import 'dart:async';

import 'package:atendimento/atendimento.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:roteiro/core.dart' show GeoPoint;

import '../support/fake_api.dart';
import '../support/fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final period = DateTime(2026, 11, 1);

  AtendimentoStore buildStore(
    FakeApi api, {
    bool enableCoordinateEditing = true,
    GeoPoint? geocoded,
    void Function(String)? onError,
    int maxPagesPerLoad = 10,
    int parallelPages = 3,
  }) {
    final repository = AtendimentoRepository(
      api,
      geocoder: geocoded == null ? null : (_) async => geocoded,
      maxPagesPerLoad: maxPagesPerLoad,
    );
    return AtendimentoStore(
      repository: repository,
      enableCoordinateEditing: enableCoordinateEditing,
      onError: onError,
      parallelPages: parallelPages,
    );
  }

  group('AtendimentoStore.load', () {
    test('avisa a primeira leva antes do fim da carga', () async {
      final gate = Completer<void>();
      final api = FakeApi(
        pages: [
          [atendimentoJson(id: 1, codePerson: '100')],
        ],
        statisticsGate: gate,
      );
      final store = buildStore(api);
      final firstData = Completer<void>();

      final loading = store.load(
        start: period,
        end: period.add(const Duration(days: 30)),
        onFirstData: firstData.complete,
      );
      await firstData.future;

      // Primeira página já plotada; as estatísticas ainda chegando.
      expect(store.loading, isTrue);
      expect(store.clients, hasLength(1));
      expect(store.markers, isNotEmpty);

      gate.complete();
      await loading;
      expect(store.loading, isFalse);
      expect(store.clients, hasLength(1));
    });

    test('carga antiga em andamento não se mistura com a nova', () async {
      final gate = Completer<void>();
      final api = FakeApi(
        pages: [
          [atendimentoJson(id: 1, codePerson: '100')],
        ],
        atendimentosGate: gate,
      );
      final store = buildStore(api);

      final first = store.load(
        start: period,
        end: period.add(const Duration(days: 30)),
      );
      await Future<void>.delayed(Duration.zero);
      // Reaplica com outro período antes da primeira terminar.
      final second = store.load(
        start: period,
        end: period.add(const Duration(days: 10)),
      );

      gate.complete();
      await Future.wait([first, second]);

      expect(store.loading, isFalse);
      expect(store.clients, hasLength(1));
      expect(store.errorMessage, isNull);
    });

    test('carrega páginas, estatísticas, contadores e títulos', () async {
      final api = FakeApi(
        pages: [
          [
            atendimentoJson(id: 1, codePerson: '100'),
            atendimentoJson(
              id: 2,
              codePerson: '200',
              situation: 'NaoVisitadoComAgenda',
            ),
            atendimentoJson(
              id: 3,
              codePerson: '300',
              situation: 'VisitadoSemAgenda',
            ),
          ],
        ],
        statistics: const <String, dynamic>{
          'TotalGeral': 3,
          'TotalVendas': 2,
          'TotalPresencial': 3,
        },
      );
      final store = buildStore(api);

      await store.load(
          start: period, end: period.add(const Duration(days: 30)));

      expect(store.loading, isFalse);
      expect(store.clients, hasLength(3));
      expect(store.services, hasLength(3));
      expect(store.rows, hasLength(3));
      expect(store.statistics!.grandTotal, 3);
      expect(store.counters.scheduled, 2);
      expect(store.counters.visited, 2);
      expect(store.counters.notVisited, 1);
      expect(store.titles, isNotEmpty);
      expect(store.markers, isNotEmpty);
      expect(store.errorMessage, isNull);
      expect(store.hasMore, isFalse);
    });

    test('filtra "sem agenda" desligado por padrão, inclusive após o load',
        () async {
      final api = FakeApi(
        pages: [
          [
            atendimentoJson(id: 1, situation: 'NaoVisitadoSemAgenda'),
            atendimentoJson(id: 2, situation: 'VisitadoComAgenda'),
          ],
        ],
      );
      final store = buildStore(api);
      expect(store.filter.showServices, isFalse);

      await store.load();

      expect(store.filter.showServices, isFalse);
      expect(store.clients, hasLength(2));
      expect(store.services, hasLength(1));
      expect(store.rows.single.id, 2);

      await store.setFilterSwitch(3, true);

      expect(store.services, hasLength(2));
    });

    test('respeita páginas cheias e permite carregar mais', () async {
      final primeiraPagina = <Map<String, dynamic>>[
        for (var i = 1; i <= 50; i++) atendimentoJson(id: i),
      ];
      final segundaPagina = <Map<String, dynamic>>[
        for (var i = 51; i <= 60; i++) atendimentoJson(id: i),
      ];
      final api = FakeApi(
        pages: [primeiraPagina, segundaPagina],
        statistics: const <String, dynamic>{'TotalGeral': 60},
      );
      final store = buildStore(api, maxPagesPerLoad: 1);

      await store.load(start: period);

      expect(store.clients, hasLength(50));
      expect(store.page, 1);
      expect(store.hasMore, isTrue);

      await store.loadMore();

      expect(store.clients, hasLength(60));
      expect(store.page, 2);
      expect(store.hasMore, isFalse);
    });

    test('erro da API vira errorMessage e não derruba a tela', () async {
      final api = FakeApi(failAtendimentos: true);
      final mensagens = <String>[];
      final store = buildStore(api, onError: mensagens.add);

      await store.load();

      expect(store.errorMessage, isNotNull);
      expect(store.loading, isFalse);
      expect(mensagens, isNotEmpty);
    });

    test('estatísticas com erro não impedem a lista', () async {
      final api = FakeApi(
        pages: [
          [atendimentoJson()],
        ],
        failStatistics: true,
      );
      final store = buildStore(api);

      await store.load();

      expect(store.statistics!.grandTotal, 0);
      expect(store.services, hasLength(1));
    });
  });

  group('AtendimentoStore filtro de atendimento', () {
    test('padrão é "Todos os clientes" e o filtro vai para o endpoint',
        () async {
      final api = FakeApi(
        pages: [
          [atendimentoJson(id: 1)],
        ],
      );
      final store = buildStore(api);

      await store.load(start: period);

      expect(store.atendimento, AtendimentoFiltro.todosClientes);
      expect(api.lastAtendimentoParams!['atendimento'], '0');
      // A página 0 não veio cheia: nada é pedido em paralelo.
      expect(api.atendimentoCalls, 2, reason: 'página 0 + página vazia');
      expect(store.rows, hasLength(1));
    });

    test('"Clientes não atendidos" liga o interruptor de cliente sem agenda',
        () async {
      final api = FakeApi(
        pages: [
          [
            atendimentoJson(
              id: 9,
              situation: 'NaoVisitadoSemAgenda',
              modality: null,
            ),
          ],
        ],
      );
      final store = buildStore(api);
      expect(store.filter.showServices, isFalse);

      await store.load(
        start: period,
        atendimentoFilter: AtendimentoFiltro.clientesNaoAtendidos,
      );

      expect(store.atendimento, AtendimentoFiltro.clientesNaoAtendidos);
      expect(api.lastAtendimentoParams!['atendimento'], '2');
      expect(store.filter.showServices, isTrue);
      expect(store.rows, hasLength(1));
    });

    test('"Clientes atendidos" não mexe no interruptor', () async {
      final store = buildStore(FakeApi(pages: []));
      await store.load();
      final before = store.filter.showServices;

      await store.load(
        atendimentoFilter: AtendimentoFiltro.clientesAtendidos,
      );

      expect(store.filter.showServices, before);
      expect(store.atendimento, AtendimentoFiltro.clientesAtendidos);
    });

    test('sair de "Clientes não atendidos" desliga o interruptor', () async {
      final api = FakeApi(
        pages: [
          [
            atendimentoJson(id: 9, situation: 'NaoVisitadoSemAgenda'),
          ],
        ],
      );
      final store = buildStore(api);

      await store.load(
        start: period,
        atendimentoFilter: AtendimentoFiltro.clientesNaoAtendidos,
      );
      expect(store.filter.showServices, isTrue);

      await store.load(
        start: period,
        atendimentoFilter: AtendimentoFiltro.todosClientes,
      );
      expect(store.filter.showServices, isFalse);
      expect(store.services, isEmpty);

      await store.load(
        start: period,
        atendimentoFilter: AtendimentoFiltro.clientesNaoAtendidos,
      );
      expect(store.filter.showServices, isTrue);

      await store.load(
        start: period,
        atendimentoFilter: AtendimentoFiltro.clientesAtendidos,
      );
      expect(store.filter.showServices, isFalse);
    });

    test('troca de modo sem passar o filtro no load', () async {
      final api = FakeApi(
        pages: [
          [
            atendimentoJson(id: 9, situation: 'NaoVisitadoSemAgenda'),
          ],
        ],
      );
      final store = buildStore(api);

      // O app escreve direto no store e chama load sem o parâmetro.
      store.atendimento = AtendimentoFiltro.clientesNaoAtendidos;
      await store.load(start: period, end: period);

      expect(store.filter.showServices, isTrue);
      expect(store.rows, hasLength(1));

      store.atendimento = AtendimentoFiltro.todosClientes;
      await store.load(start: period, end: period);

      expect(store.filter.showServices, isFalse);
      expect(store.rows, isEmpty);
      expect(store.clients, hasLength(1), reason: 'os dados continuam lá');

      store.atendimento = AtendimentoFiltro.clientesNaoAtendidos;
      await store.load(start: period, end: period);
      expect(store.filter.showServices, isTrue);

      store.atendimento = AtendimentoFiltro.clientesAtendidos;
      await store.load(start: period, end: period);

      expect(store.filter.showServices, isFalse);
      expect(store.rows, isEmpty);
    });

    test('clientes com o mesmo id não são deduplicados por pessoa', () async {
      final api = FakeApi(
        pages: [
          [
            atendimentoJson(id: 0, situation: 'NaoVisitadoSemAgenda'),
            atendimentoJson(
              id: 0,
              codePerson: '200',
              situation: 'NaoVisitadoSemAgenda',
            ),
          ],
        ],
      );
      final store = buildStore(api);

      await store.load(
        start: period,
        atendimentoFilter: AtendimentoFiltro.clientesNaoAtendidos,
      );

      expect(store.rows, hasLength(2));
    });
  });

  group('AtendimentoStore carregamento progressivo', () {
    test('plota cada página antes de a próxima chegar', () async {
      final gate = Completer<void>();
      final api = FakeApi(
        pages: [
          [atendimentoJson(id: 1)],
          [atendimentoJson(id: 2, codePerson: '200')],
        ],
        pageGates: {1: gate},
      );
      final store = buildStore(api);

      final loading = store.load(start: period);

      // Dá tempo de a 1ª página chegar e ser plotada.
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(store.loading, isTrue);
      expect(store.rows, hasLength(1), reason: 'só a 1ª página já veio');

      gate.complete();
      await loading;

      expect(store.rows, hasLength(2));
    });
  });

  group('AtendimentoStore páginas em paralelo', () {
    test('uma página por vez faz só os pedidos necessários', () async {
      final api = FakeApi(pages: [
        [atendimentoJson(id: 1)],
      ]);
      final store = buildStore(api, parallelPages: 1);

      await store.load(start: period);

      expect(api.atendimentoCalls, 2, reason: 'página 0 + página vazia');
    });

    test('depois de uma página cheia pede as próximas juntas, na ordem',
        () async {
      final gate = Completer<void>();
      final api = FakeApi(
        pages: [
          [atendimentoJson(id: 1, codePerson: '100')],
          [atendimentoJson(id: 2, codePerson: '200')],
          [atendimentoJson(id: 3, codePerson: '300')],
          [atendimentoJson(id: 4, codePerson: '400')],
        ],
        // A página 1 é a última a responder.
        pageGates: {1: gate},
      );
      final repository =
          AtendimentoRepository(api, pageSize: 1, maxPagesPerLoad: 10);
      final store =
          AtendimentoStore(repository: repository, parallelPages: 3);

      final loading = store.load(start: period);
      await Future<void>.delayed(const Duration(milliseconds: 80));

      // Página 0 cheia → 1, 2 e 3 pedidas juntas; 2 e 3 esperam a 1.
      expect(api.atendimentoCalls, 4);
      expect(store.clients.map((a) => a.id).toList(), [1]);

      gate.complete();
      await loading;

      expect(store.clients.map((a) => a.id).toList(), [1, 2, 3, 4]);
      expect(store.loading, isFalse);
    });

    test('totais aparecem antes da última página', () async {
      final gate = Completer<void>();
      final api = FakeApi(
        pages: [
          [atendimentoJson(id: 1)],
        ],
        statistics: const {'TotalGeral': 7},
        pageGates: {1: gate},
      );
      final store = buildStore(api);

      final loading = store.load(start: period);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(store.loading, isTrue);
      expect(store.statistics, isNotNull);

      gate.complete();
      await loading;
    });
  });

  group('AtendimentoStore filtros', () {
    test('setFilterSwitch recalcula lista, contadores e marcadores', () async {
      final api = FakeApi(
        pages: [
          [
            atendimentoJson(id: 1, situation: 'VisitadoComAgenda'),
            atendimentoJson(id: 2, situation: 'NaoVisitadoComAgenda'),
          ],
        ],
      );
      final store = buildStore(api);
      await store.load();
      final antes = store.markers.length;

      await store.setFilterSwitch(1, false);

      expect(store.filter.showCheckAndService, isFalse);
      expect(store.services.map((a) => a.id), isNot(contains(1)));
      expect(store.counters.scheduled, 1);
      expect(store.markers.length, lessThan(antes));
    });

    test('setShowClient é só uma preferência de exibição', () async {
      final store = buildStore(FakeApi(pages: []));
      await store.load();

      store.setShowClient(true);

      expect(store.showClient, isTrue);
    });

    test('selecionar preenche Street View e limpar zera', () async {
      final api = FakeApi(
        pages: [
          [atendimentoJson(id: 1, latClient: -8.05, lonClient: -34.9)],
        ],
      );
      final store = buildStore(api);
      await store.load();

      store.select(store.services.first);

      expect(store.selected, isNotNull);
      expect(store.showCard, isTrue);
      expect(store.streetViewCoord, isNotNull);

      store.clearSelection();

      expect(store.selected, isNull);
      expect(store.showCard, isFalse);
      expect(store.streetViewCoord, isNull);
    });
  });

  group('AtendimentoStore coordenada', () {
    test('alteração só é habilitada quando permitida', () async {
      final api = FakeApi(
        pages: [
          [atendimentoJson(id: 1)],
        ],
      );
      final store = buildStore(api, enableCoordinateEditing: false);
      await store.load();

      store.startCoordinateEdit(store.services.first);
      await store.setCoordinateEditing(true);

      expect(store.editing, isNull);
      expect(store.canEditCoordinate, isFalse);
      expect(await store.saveCoordinate(), isFalse);
    });

    test('arrastar move o pino e salvar grava no backend', () async {
      final api = FakeApi(
        pages: [
          [atendimentoJson(id: 1, codePerson: '100')],
        ],
      );
      final store = buildStore(api);
      await store.load();

      await store.setCoordinateEditing(true);
      store.startCoordinateEdit(store.services.first);
      store.moveEditingCoordinate(const LatLng(-9.0, -35.0));

      expect(store.editingCoord!.latitude, -9.0);
      expect(store.markers.single.position.latitude, -9.0);

      final saved = await store.saveCoordinate();

      expect(saved, isTrue);
      expect(api.updates.single['latitude'], '-9.0');
      expect(store.clients.single.latClient, -9.0);
      expect(store.editing, isNull);
    });

    test('falha ao salvar mantém o modo de edição', () async {
      final api = FakeApi(
        pages: [
          [atendimentoJson(id: 1)],
        ],
        failUpdate: true,
      );
      final store = buildStore(api);
      await store.load();

      await store.setCoordinateEditing(true);
      store.startCoordinateEdit(store.services.first);
      store.moveEditingCoordinate(const LatLng(-9.0, -35.0));

      final saved = await store.saveCoordinate();

      expect(saved, isFalse);
      expect(store.editing, isNotNull);
      expect(store.errorMessage, 'não salvou');
      expect(store.clients.single.latClient, isNot(-9.0));
    });

    test('cancelar restaura a coordenada original', () async {
      final api = FakeApi(
        pages: [
          [atendimentoJson(id: 1, latClient: -8.05, lonClient: -34.9)],
        ],
      );
      final store = buildStore(api);
      await store.load();

      await store.setCoordinateEditing(true);
      store.startCoordinateEdit(store.services.first);
      store.moveEditingCoordinate(const LatLng(-9.0, -35.0));
      await store.cancelCoordinateEdit();

      expect(store.editing, isNull);
      expect(store.editingCoord, isNull);
      expect(store.clients.single.latClient, -8.05);
      expect(store.markers.single.position.latitude, -8.05);
    });

    test('alterar endereço geocodifica e move o pino', () async {
      final api = FakeApi(
        pages: [
          [atendimentoJson(id: 1)],
        ],
      );
      final store = buildStore(api, geocoded: const GeoPoint(-7.5, -35.5));
      await store.load();

      await store.setCoordinateEditing(true);
      store.startCoordinateEdit(store.services.first);

      final ok = await store.changeAddress('Rua Nova, 100');

      expect(ok, isTrue);
      expect(store.editingCoord!.latitude, -7.5);
      expect(store.editingCoord!.longitude, -35.5);
    });

    test('endereço sem geocoder mantém o pino e avisa', () async {
      final api = FakeApi(
        pages: [
          [atendimentoJson(id: 1)],
        ],
      );
      final store = buildStore(api);
      await store.load();

      await store.setCoordinateEditing(true);
      store.startCoordinateEdit(store.services.first);
      final ok = await store.changeAddress('Rua Nova, 100');

      expect(ok, isFalse);
      expect(store.errorMessage, isNotNull);
    });

    test('com a edição desligada a gravação é bloqueada', () async {
      final api = FakeApi(
        pages: [
          [atendimentoJson(id: 1)],
        ],
      );
      final store = buildStore(api);
      await store.load();

      // No Web a edição já nasce ligada; aqui desligamos de propósito.
      await store.setCoordinateEditing(false);
      store.startCoordinateEdit(store.services.first);
      store.moveEditingCoordinate(const LatLng(-9.0, -35.0));

      final saved = await store.saveCoordinate();

      expect(saved, isFalse);
      expect(api.updates, isEmpty);
    });

    test('arrastar pinta o pino de vermelho e ao soltar volta ao alvo',
        () async {
      final store = buildStore(
        FakeApi(pages: [
          [atendimentoJson(id: 1)],
        ]),
      );
      await store.load();
      await store.setCoordinateEditing(true);

      final red = await store.markerFactory.coordinateSelectedIcon;
      final blue = await store.markerFactory.coordinateIcon;

      Marker cliente() => store.markers.firstWhere(
            (marker) => marker.markerId.value.startsWith('VisitadoComAgenda_'),
          );

      cliente().onDragStart!(cliente().position);
      await pumpEventQueue();

      expect(cliente().icon, same(red));

      cliente().onDragEnd!(const LatLng(-9.0, -35.0));
      await pumpEventQueue();

      expect(cliente().icon, same(blue));
    });

    test('ligar o modo deixa os pinos de cliente arrastáveis', () async {
      final store = buildStore(
        FakeApi(pages: [
          [atendimentoJson(id: 1)],
        ]),
      );
      await store.load();

      Marker cliente() => store.markers.firstWhere(
            (marker) => marker.markerId.value.startsWith('VisitadoComAgenda_'),
          );

      expect(cliente().draggable, isFalse);

      await store.setCoordinateEditing(true);

      expect(cliente().draggable, isTrue);
      expect(store.canEditCoordinate, isTrue);
    });

    test('edição nasce desligada; o botão do app liga', () async {
      final store = buildStore(FakeApi(pages: []));

      expect(store.coordinateEditing, isFalse);
      expect(store.canEditCoordinate, isFalse);

      await store.setCoordinateEditing(true);

      expect(store.coordinateEditing, isTrue);
      expect(store.canEditCoordinate, isTrue);
    });
  });

  group('AtendimentoStore Street View', () {
    test('abre na coordenada do atendimento, não na do cliente', () async {
      final store = buildStore(
        FakeApi(
          pages: [
            [
              atendimentoJson(
                id: 1,
                latClient: -8.05,
                lonClient: -34.9,
                latService: -8.06,
                lonService: -34.91,
              ),
            ],
          ],
        ),
      );
      await store.load();

      store.select(store.clients.single);

      expect(store.streetViewCoord!.latitude, closeTo(-8.06, 1e-9));
      expect(store.streetViewCoord!.longitude, closeTo(-34.91, 1e-9));
    });

    test('sem coordenada de atendimento usa a do cliente', () async {
      final store = buildStore(
        FakeApi(pages: [
          [atendimentoJson(id: 1, latClient: -8.05, lonClient: -34.9)],
        ]),
      );
      await store.load();

      store.select(store.clients.single);

      expect(store.streetViewCoord!.latitude, closeTo(-8.05, 1e-9));
    });

    test('tocar no pino do cliente usa a coordenada do cliente', () async {
      final store = buildStore(
        FakeApi(pages: [
          [
            atendimentoJson(
              id: 1,
              latClient: -8.05,
              lonClient: -34.9,
              latService: -8.06,
              lonService: -34.91,
            ),
          ],
        ]),
      );
      await store.load();

      final clientMarker = store.markers.firstWhere(
        (marker) => marker.markerId.value.startsWith('VisitadoComAgenda_'),
      );
      clientMarker.onTap!();

      expect(store.streetViewCoord!.latitude, closeTo(-8.05, 1e-9));

      final serviceMarker =
          store.markers.firstWhere((marker) => marker.markerId.value == '1');
      serviceMarker.onTap!();

      expect(store.streetViewCoord!.latitude, closeTo(-8.06, 1e-9));
    });
  });

  group('AtendimentoStore janela de detalhes', () {
    test('fechar a janela não tira a seleção nem o card', () async {
      final store = buildStore(
        FakeApi(pages: [
          [atendimentoJson(id: 1)],
        ]),
      );
      await store.load();

      final atendimento = store.clients.single;
      store.select(atendimento);

      expect(store.showInfoWindow, isTrue);
      expect(store.selected, same(atendimento));

      store.closeInfoWindow();

      expect(store.showInfoWindow, isFalse);
      expect(store.selected, same(atendimento));
      expect(store.streetViewCoord, isNotNull);

      store.clearSelection();

      expect(store.selected, isNull);
      expect(store.showInfoWindow, isFalse);
      expect(store.streetViewCoord, isNull);
    });
  });

  group('AtendimentoTitleFactory', () {
    test('numera o atendimento e omite "sem agenda e não atendido"', () {
      const factory = AtendimentoTitleFactory();

      final numerado = factory.titleFor(atendimento(), position: 3);
      final semAgenda = factory.titleFor(
        atendimento(situation: 'NaoVisitadoSemAgenda'),
        position: 2,
      );
      final cliente = factory.titleFor(
        atendimento(situation: 'NaoVisitadoSemAgenda'),
      );

      expect(numerado!.title, '3 - Cliente Um');
      expect(semAgenda!.title, 'Cliente Um');
      expect(cliente!.title, 'Cliente Um');
    });

    test('sem coordenada não cria título', () {
      const factory = AtendimentoTitleFactory();
      final semCoord = atendimento(latClient: null, lonClient: null);

      expect(factory.titleFor(semCoord), isNull);
    });
  });
}
