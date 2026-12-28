import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_floating_map_marker_titles_core/model/floating_marker_title_info.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
// ignore: library_prefixes
import 'package:latlong2/latlong.dart' as latlng;
import 'package:mobx/mobx.dart';

import '../../core/atendimento.dart';
import '../../core/atendimento_filter.dart';
import '../../core/atendimento_filtro.dart';
import '../../core/atendimento_query.dart';
import '../../core/atendimento_situacao.dart';
import '../../core/atendimento_statistics.dart';
import '../../data/atendimento_api.dart';
import '../../data/atendimento_repository.dart';
import 'atendimento_marker_factory.dart';
import 'atendimento_title_factory.dart';

part 'atendimento_store.g.dart';

/// Estado da tela de atendimento: filtro, paginação, marcadores, títulos,
/// seleção e alteração de coordenada.
///
/// As regras de dados ficam no [AtendimentoRepository]; aqui só mora o que é
/// tela: o que mostrar no mapa/lista e como reagir às ações do usuário.
/// Avisado quando a primeira leva de dados de [AtendimentoStoreBase.load]
/// já está plotada.
typedef AtendimentoFirstDataCallback = void Function();

class AtendimentoStore = AtendimentoStoreBase with _$AtendimentoStore;

abstract class AtendimentoStoreBase with Store {
  AtendimentoStoreBase({
    required this.repository,
    this.filter = const AtendimentoFilter(),
    this.enableCoordinateEditing = false,
    this.onError,
    AtendimentoMarkerFactory? markerFactory,
    this.titleFactory = const AtendimentoTitleFactory(),
    this.parallelPages = 3,
  })  : markerFactory = markerFactory ??
            AtendimentoMarkerFactory(
              // No mobile: cliente 66px e atendimento 50px (em pixels do
              // bitmap; é o que dá o tamanho certo na tela do aparelho).
              clientIconSize: kIsWeb ? 25 : 66,
              serviceIconSize: kIsWeb ? 25 : 50,
            ),
        // Nasce desligada: no BackOffice o botão "Alterar coordenadas" do
        // painel lateral liga/desliga, como era no app antigo. No Android
        // nunca liga.
        coordinateEditing = false;

  final AtendimentoRepository repository;

  /// Quantas páginas de [load] são pedidas ao servidor ao mesmo tempo.
  ///
  /// O tempo de cada página é quase todo espera do servidor; pedir algumas
  /// juntas reduz o tempo total. As páginas continuam sendo entregues ao
  /// mapa na ordem (a numeração dos títulos depende dela). Use 1 para o
  /// comportamento antigo, uma página por vez.
  final int parallelPages;

  /// Habilita o modo de alteração de coordenada (somente Web).
  final bool enableCoordinateEditing;

  final void Function(String message)? onError;

  final AtendimentoMarkerFactory markerFactory;
  final AtendimentoTitleFactory titleFactory;

  // ---------------------------------------------------------------- dados

  /// Linhas cruas devolvidas pela API (atendimentos + clientes do período).
  @observable
  ObservableList<Atendimento> clients = ObservableList.of([]);

  /// Atendimentos visíveis no filtro atual (marcadores de atendimento).
  @observable
  ObservableList<Atendimento> services = ObservableList.of([]);

  /// Clientes visíveis no filtro atual (marcadores de cliente).
  @observable
  ObservableList<Atendimento> visibleClients = ObservableList.of([]);

  @observable
  AtendimentoStatistics? statistics;

  @observable
  AtendimentoCounters counters = AtendimentoCounters.empty;

  @observable
  bool haveServices = false;

  @observable
  bool loading = false;

  @observable
  bool loadingMore = false;

  /// Identifica a chamada de [load] mais recente.
  int _loadGeneration = 0;

  @observable
  String? errorMessage;

  @observable
  int page = 0;

  // --------------------------------------------------------------- filtros

  @observable
  AtendimentoFilter filter;

  @observable
  bool showClient = false;

  /// Filtro "Atendimento" (obrigatório; "Todos os clientes" é o padrão).
  @observable
  AtendimentoFiltro atendimento = AtendimentoFiltro.todosClientes;

  /// Alias usado por consumidores que preferem o nome completo.
  AtendimentoFiltro get atendimentoFiltro => atendimento;
  set atendimentoFiltro(AtendimentoFiltro value) => atendimento = value;

  /// Alias no plural do filtro.
  AtendimentoFiltro get atendimentos => atendimento;
  set atendimentos(AtendimentoFiltro value) => atendimento = value;

  @observable
  DateTime? startDate;

  @observable
  DateTime? endDate;

  @observable
  String? agent;

  @observable
  String? agentName;

  @observable
  String? supervisor;

  @observable
  String? supervisorName;

  @observable
  String? client;

  @observable
  String? clientName;

  /// `Vendas` / `Não Vendas`.
  @observable
  String? serviceType;

  /// `Presencial` / `Remoto`.
  @observable
  String? modality;

  // ------------------------------------------------------------------ mapa

  @observable
  ObservableList<Marker> markers = ObservableList.of([]);

  @observable
  Set<Polyline> polylines = <Polyline>{};

  @observable
  ObservableList<FloatingMarkerTitleInfo> titles = ObservableList.of([]);

  @observable
  Atendimento? selected;

  @observable
  MarkerId? selectedMarkerId;

  @observable
  LatLng? streetViewCoord;

  /// Janela de detalhes do pino selecionado (o card de Street View continua
  /// visível quando ela é fechada, como no Gestão/BackOffice antigos).
  @observable
  bool showInfoWindow = false;

  /// Lista (mobile) x mapa (web e mobile).
  @observable
  bool isMap = false;

  // ------------------------------------------------- alteração de coordenada

  @observable
  bool coordinateEditing;

  @observable
  Atendimento? editing;

  @observable
  LatLng? editingCoord;

  @observable
  bool savingCoordinate = false;

  /// Nome do endereço digitado no modo de alteração (Web).
  @observable
  String? editingAddress;

  int _markerRequest = 0;

  /// Último modo do filtro "Atendimento" que passou pelo `load`.
  AtendimentoFiltro _atendimentoCarregado = AtendimentoFiltro.todosClientes;

  bool get showCard => selected != null;

  bool get canEditCoordinate => enableCoordinateEditing && coordinateEditing;

  /// Atendimentos exibidos na lista/grade, sem repetir o mesmo atendimento.
  ///
  /// O `Id` do OData **não** identifica um atendimento: nos retornos de
  /// clientes ele é o id do cliente (CNPJ), repetido em todos os dias do
  /// período. Deduplicar só pelo `Id` sumia com 24 dos 25 dias de cada
  /// cliente. A chave é o atendimento em si: id + cliente + data/hora (as
  /// duplicatas de paginação têm os três iguais).
  List<Atendimento> get rows {
    final seen = <String>{};
    final result = <Atendimento>[];
    for (final atendimento in services) {
      final key = '${atendimento.id}|${atendimento.codePerson}|'
          '${atendimento.startDate.toIso8601String()}';
      if (seen.add(key)) result.add(atendimento);
    }
    return result;
  }

  bool get hasMore {
    final total = statistics?.grandTotal ?? 0;
    if (total <= 0) return false;
    return clients.length < total;
  }

  AtendimentoQuery get query => AtendimentoQuery(
        startDate: startDate,
        endDate: endDate,
        supervisor: supervisor,
        agent: agent,
        client: client,
        serviceType: serviceType,
        modality: modality,
        atendimento: atendimento,
      );

  // ---------------------------------------------------------------- ações

  /// Carrega estatísticas e as primeiras páginas para o período/filtros.
  ///
  /// Cada página é plotada assim que chega. [onFirstData] é chamado quando a
  /// primeira leva já está no mapa (ou quando a carga termina sem dados), para
  /// o app fechar o "Carregando..." e deixar o usuário navegar enquanto as
  /// demais páginas e as estatísticas chegam ([loading] continua `true` até o
  /// fim).
  @action
  Future<void> load({
    DateTime? start,
    DateTime? end,
    String? agentCode,
    String? agentNameValue,
    String? supervisorCode,
    String? supervisorNameValue,
    String? clientCode,
    String? clientNameValue,
    String? type,
    String? modalityValue,
    AtendimentoFiltro? atendimentoFilter,
    AtendimentoFiltro? atendimentoFiltro,
    AtendimentoFiltro? atendimento,
    AtendimentoFirstDataCallback? onFirstData,
  }) async {
    // Cada `load` invalida o anterior: se o usuário reaplicar o filtro com a
    // carga anterior ainda em andamento, as respostas antigas são descartadas
    // em vez de se misturarem com as novas.
    final generation = ++_loadGeneration;
    bool stale() => generation != _loadGeneration;

    var firstDataNotified = false;
    void notifyFirstData() {
      if (firstDataNotified) return;
      firstDataNotified = true;
      onFirstData?.call();
    }

    startDate = start == null ? null : AtendimentoQuery.startOfDay(start);
    endDate = end == null ? null : AtendimentoQuery.endOfDay(end);
    agent = agentCode;
    agentName = agentNameValue;
    supervisor = supervisorCode;
    supervisorName = supervisorNameValue;
    client = clientCode;
    clientName = clientNameValue;
    serviceType = type;
    modality = modalityValue;
    final filtroSelecionado =
        atendimentoFilter ?? atendimentoFiltro ?? atendimento;
    if (filtroSelecionado != null) this.atendimento = filtroSelecionado;

    // O interruptor "cliente sem agenda" nasce **desmarcado**. O filtro
    // "Clientes não atendidos" pode trazer clientes sem agenda; nesse caso o
    // interruptor é ligado para a lista não vir vazia (como era no antigo
    // "Não Atendidos").
    //
    // A troca é medida contra o último modo **carregado** (e não contra o
    // valor anterior do campo): o app pode escrever no store antes de chamar
    // `load`.
    final saiuDeClientesNaoAtendidos =
        _atendimentoCarregado == AtendimentoFiltro.clientesNaoAtendidos &&
            this.atendimento != AtendimentoFiltro.clientesNaoAtendidos;
    if (this.atendimento == AtendimentoFiltro.clientesNaoAtendidos) {
      if (!filter.showServices) {
        filter = filter.copyWith(showServices: true);
      }
    } else if (saiuDeClientesNaoAtendidos && filter.showServices) {
      filter = filter.copyWith(showServices: false);
    }
    _atendimentoCarregado = this.atendimento;

    loading = true;
    errorMessage = null;
    page = 0;

    try {
      // As estatísticas correm em paralelo com os atendimentos; a tela vai
      // sendo plotada conforme cada página chega.
      final statsFuture = repository.fetchStatistics(query);
      // Os totais aparecem assim que chegam, sem esperar a última página.
      // Até lá ficam vazios (o painel mostra "…"), em vez dos da busca
      // anterior.
      statistics = null;
      statsFuture.then((stats) {
        if (stale()) return;
        statistics =
            stats.isSuccess ? stats.value : AtendimentoStatistics.empty;
      }).ignore();

      clients.clear();
      services.clear();
      visibleClients.clear();
      haveServices = false;

      // Até [parallelPages] páginas em voo ao mesmo tempo; cada uma é
      // entregue na ordem (0, 1, 2...), mesmo que uma posterior chegue antes.
      // Como antes, o fim é a primeira página vazia (ou o limite de páginas):
      // depois dela nada novo é pedido e as já em voo são descartadas. Não
      // se usa "página incompleta" como fim porque o servidor pode limitar o
      // tamanho da página sem avisar.
      final inFlight = <int, Future<AtendimentoResult<AtendimentoPage>>>{};
      var nextToRequest = 0;
      var endReached = false;
      // Começa com uma página só. Só quando uma página volta cheia (há mais
      // dados) as seguintes passam a ser pedidas em paralelo: a consulta de
      // um representante, que cabe numa página, não gera pedidos à toa.
      var window = 1;
      void requestMore() {
        while (!endReached &&
            inFlight.length < window &&
            nextToRequest < repository.maxPagesPerLoad) {
          inFlight[nextToRequest] =
              repository.fetchPage(query: query, page: nextToRequest);
          nextToRequest++;
        }
      }

      try {
        requestMore();
        while (inFlight.containsKey(page)) {
          final result = await inFlight.remove(page)!;
          if (stale()) return;
          if (!result.isSuccess) {
            _fail(result.errorMessage ?? 'Falha ao carregar atendimentos.');
            break;
          }

          final data = result.value!;
          haveServices = haveServices || data.haveServices;
          clients.addAll(data.services);
          page++;
          window = data.services.length >= repository.pageSize
              ? math.max(1, parallelPages)
              : 1;

          // Plota já a página que chegou.
          await _rebuild();
          if (stale()) return;
          // A primeira página já está no mapa: quem chamou pode liberar a
          // tela (fechar o "Carregando...") enquanto o resto continua.
          notifyFirstData();

          if (data.services.isEmpty || page >= repository.maxPagesPerLoad) {
            endReached = true;
            break;
          }
          requestMore();
        }
      } finally {
        // Páginas pedidas além do fim (ou de uma busca abandonada): o
        // resultado não é usado, e um erro nelas não deve virar exceção
        // solta.
        for (final pending in inFlight.values) {
          pending.ignore();
        }
      }

      final stats = await statsFuture;
      if (stale()) return;
      statistics = stats.isSuccess ? stats.value : AtendimentoStatistics.empty;
    } finally {
      if (!stale()) loading = false;
      // Sem dados (erro/vazio) também libera quem está esperando.
      notifyFirstData();
    }
  }

  /// Carrega a próxima página (scroll/grid no Web).
  @action
  Future<void> loadMore() async {
    if (loadingMore || loading || !hasMore) return;

    loadingMore = true;
    try {
      final result = await repository.fetchPage(query: query, page: page);
      if (!result.isSuccess) {
        _fail(result.errorMessage ?? 'Falha ao carregar mais atendimentos.');
        return;
      }
      final data = result.value!;
      haveServices = haveServices || data.haveServices;
      clients.addAll(data.services);
      page++;
      await _rebuild();
    } finally {
      loadingMore = false;
    }
  }

  @action
  Future<void> setFilter(AtendimentoFilter value) async {
    filter = value;
    await _rebuild();
  }

  @action
  Future<void> setFilterSwitch(int switchValue, bool? value) async {
    filter = filter.toggle(switchValue, value ?? false);
    await _rebuild();
  }

  @action
  void setShowClient(bool? value) => showClient = value ?? false;

  @action
  void setMap(bool value) => isMap = value;

  @action
  void select(
    Atendimento atendimento, {
    MarkerId? markerId,
    LatLng? coordinate,
  }) {
    selected = atendimento;
    selectedMarkerId = markerId;
    showInfoWindow = true;
    // O Street View abre no ponto do pino clicado, como no BackOffice: a
    // coordenada do atendimento quando o pino é o dele e a do cliente quando
    // é o pino do cliente. Antes a ordem era sempre "cliente primeiro", o que
    // abria o panorama no endereço do cliente mesmo clicando no atendimento.
    final point = atendimento.locationForMap;
    final coord = coordinate ??
        (point == null ? null : LatLng(point.latitude, point.longitude));
    if (coord != null) streetViewCoord = coord;
  }

  /// Fecha só a janela de detalhes; a seleção (e o card) continua.
  @action
  void closeInfoWindow() => showInfoWindow = false;

  @action
  void clearSelection() {
    selected = null;
    selectedMarkerId = null;
    showInfoWindow = false;
    streetViewCoord = null;
    if (editing != null && !savingCoordinate) {
      unawaited(cancelCoordinateEdit());
    }
  }

  @action
  Future<void> setCoordinateEditing(bool value) async {
    coordinateEditing = value;
    if (!value) await cancelCoordinateEdit();
    await _rebuild();
  }

  /// Inicia a alteração da coordenada do cliente selecionado.
  @action
  void startCoordinateEdit(Atendimento atendimento) {
    if (!enableCoordinateEditing) return;
    editing = atendimento;
    editingAddress = null;
    final coord = atendimento.clientLocation;
    editingCoord =
        coord == null ? null : LatLng(coord.latitude, coord.longitude);
    selected = atendimento;
  }

  /// Move o pino enquanto o usuário arrasta (ou depois de geocodificar).
  @action
  void moveEditingCoordinate(LatLng coord) {
    editingCoord = coord;
    _refreshEditingMarker();
  }

  /// Geocodifica o endereço digitado e move o pino (Web).
  @action
  Future<bool> changeAddress(String address) async {
    if (!enableCoordinateEditing || editing == null) return false;

    editingAddress = address;
    final geo = await repository.geocodeAddress(address);
    if (geo == null) {
      _fail('Não foi possível localizar o endereço informado.');
      return false;
    }

    moveEditingCoordinate(LatLng(geo.latitude, geo.longitude));
    return true;
  }

  /// Grava a nova coordenada do cliente no backend.
  @action
  Future<bool> saveCoordinate() async {
    final atendimento = editing;
    final coord = editingCoord;
    if (!enableCoordinateEditing ||
        !coordinateEditing ||
        atendimento == null ||
        coord == null) {
      return false;
    }

    savingCoordinate = true;
    try {
      final result = await repository.saveClientCoordinate(
        codePerson: atendimento.codePerson,
        latitude: coord.latitude,
        longitude: coord.longitude,
      );

      if (!result.isSuccess) {
        _fail(result.errorMessage ?? 'Não foi possível salvar a coordenada.');
        return false;
      }

      _applyCoordinate(atendimento.codePerson, coord);
      editing = null;
      editingCoord = null;
      editingAddress = null;
      await _rebuild();
      return true;
    } finally {
      savingCoordinate = false;
    }
  }

  @action
  Future<void> cancelCoordinateEdit() async {
    editing = null;
    editingCoord = null;
    editingAddress = null;
    await _rebuild();
  }

  // ------------------------------------------------------------- interno

  void _fail(String message) {
    errorMessage = message;
    onError?.call(message);
  }

  void _applyCoordinate(String codePerson, LatLng coord) {
    for (var i = 0; i < clients.length; i++) {
      if (clients[i].codePerson != codePerson) continue;
      clients[i] = clients[i].copyWith(
        latClient: coord.latitude,
        lonClient: coord.longitude,
      );
    }
    final current = selected;
    if (current != null && current.codePerson == codePerson) {
      selected = current.copyWith(
        latClient: coord.latitude,
        lonClient: coord.longitude,
      );
    }
  }

  /// Recalcula lista visível, contadores, marcadores, linhas e títulos.
  @action
  Future<void> _rebuild() async {
    final visibleServices = <Atendimento>[];
    final visibleClients = <Atendimento>[];

    for (final atendimento in clients) {
      if (filter.matches(atendimento)) visibleServices.add(atendimento);
      if (filter.matchesAsClient(atendimento) &&
          atendimento.hasValidClientCoord) {
        visibleClients.add(atendimento);
      }
    }

    services = ObservableList.of(visibleServices);
    this.visibleClients = ObservableList.of(visibleClients);
    counters = AtendimentoCounters.from(clients, filter);

    _buildTitles(visibleServices, visibleClients);
    await _buildMarkers(visibleServices, visibleClients);
  }

  void _buildTitles(
    List<Atendimento> servicesToPlot,
    List<Atendimento> clientsToPlot,
  ) {
    final byClient = <String, FloatingMarkerTitleInfo>{};

    final pins = servicesToPlot
        .where((a) =>
            a.situacao != AtendimentoSituacao.naoVisitadoSemAgenda &&
            a.hasValidServiceCoord)
        .toList();

    for (var i = 0; i < pins.length; i++) {
      final atendimento = pins[i];
      final title = titleFactory.titleFor(atendimento, position: i + 1);
      if (title == null) continue;
      byClient.putIfAbsent(_clientKey(atendimento), () => title);
    }

    for (final atendimento in clientsToPlot) {
      final title = titleFactory.titleFor(atendimento);
      if (title == null) continue;
      byClient.putIfAbsent(_clientKey(atendimento), () => title);
    }

    titles = ObservableList.of(byClient.values.toList());
  }

  Future<void> _buildMarkers(
    List<Atendimento> servicesToPlot,
    List<Atendimento> clientsToPlot,
  ) async {
    final request = ++_markerRequest;

    final markers = <Marker>{};
    final polylines = <Polyline>{};
    final clientMarkerKeys = <String>{};

    for (final atendimento in clientsToPlot) {
      final coord = atendimento.clientLocation;
      if (coord == null) continue;

      final markerId = MarkerId(
        '${atendimento.situationService}_${_clientKey(atendimento)}',
      );
      if (!clientMarkerKeys.add(markerId.value)) continue;

      final isEditing =
          coordinateEditing && editing?.codePerson == atendimento.codePerson;
      final position = isEditing && editingCoord != null
          ? editingCoord!
          : LatLng(coord.latitude, coord.longitude);

      markers.add(
        Marker(
          markerId: markerId,
          position: position,
          // No modo de alteração todos os clientes viram alvo (como no
          // BackOffice antigo); o que está sendo arrastado usa o alvo
          // selecionado. Fora do modo, fica o ícone da situação.
          icon: await _iconOrFallback(
            isEditing
                ? markerFactory.coordinateSelectedIcon
                : coordinateEditing
                    ? markerFactory.coordinateIcon
                    : markerFactory.forClient(atendimento),
          ),
          zIndexInt: isEditing ? 1000 : 0,
          draggable: coordinateEditing && !savingCoordinate,
          // Enquanto arrasta o pino fica vermelho; ao soltar volta ao alvo
          // azul (como no BackOffice antigo).
          onDragStart: (_) => _markDragging(markerId, dragging: true),
          onDragEnd: (newCoord) {
            if (!enableCoordinateEditing) return;
            _markDragging(markerId, dragging: false);
            startCoordinateEdit(atendimento);
            moveEditingCoordinate(newCoord);
          },
          onTap: () {
            select(atendimento, markerId: markerId, coordinate: position);
            // No modo de alteração, tocar no pino do cliente já abre o card
            // de confirmação (sem precisar arrastar).
            if (coordinateEditing) startCoordinateEdit(atendimento);
          },
        ),
      );
    }

    for (final atendimento in servicesToPlot) {
      final coord = atendimento.serviceLocation;
      if (coord == null) continue;

      final isEditing =
          coordinateEditing && editing?.codePerson == atendimento.codePerson;
      if (isEditing && editingCoord != null) {
        // O pino do atendimento acompanha o cliente enquanto ele é movido.
        continue;
      }

      final position = LatLng(coord.latitude, coord.longitude);

      if (atendimento.isFarAway &&
          (atendimento.situacao?.isVisited ?? false) &&
          atendimento.hasValidClientCoord) {
        polylines.add(
          Polyline(
            polylineId: PolylineId('atendimento_${atendimento.id}'),
            color: Colors.red,
            points: [
              LatLng(atendimento.latClient!, atendimento.lonClient!),
              position,
            ],
            width: 2,
          ),
        );
      }

      markers.add(
        Marker(
          markerId: MarkerId('${atendimento.id}'),
          position: position,
          icon: await _iconOrFallback(
            markerFactory.forAtendimento(atendimento),
          ),
          zIndexInt: 999,
          onTap: () => select(
            atendimento,
            markerId: MarkerId('${atendimento.id}'),
            coordinate: position,
          ),
        ),
      );
    }

    // Uma nova requisição de marcadores já começou: descarta esta.
    if (request != _markerRequest) return;

    this.markers = ObservableList.of(markers.toList());
    this.polylines = polylines;
  }

  /// Troca só o ícone do pino do cliente: vermelho durante o arrasto e alvo
  /// azul quando solta.
  Future<void> _markDragging(
    MarkerId markerId, {
    required bool dragging,
  }) async {
    if (markers.indexWhere((marker) => marker.markerId == markerId) < 0) {
      return;
    }

    final icon = await _iconOrFallback(
      dragging
          ? markerFactory.coordinateSelectedIcon
          : markerFactory.coordinateIcon,
    );

    final index = markers.indexWhere((marker) => marker.markerId == markerId);
    if (index < 0) return;
    markers[index] = markers[index].copyWith(iconParam: icon);
  }

  void _refreshEditingMarker() {
    final atendimento = editing;
    final coord = editingCoord;
    if (atendimento == null || coord == null) return;

    final key = _clientKey(atendimento);
    final markerId = MarkerId('${atendimento.situationService}_$key');
    final index = markers.indexWhere((m) => m.markerId == markerId);
    if (index < 0) return;

    final current = markers[index];
    markers[index] = current.copyWith(positionParam: coord);

    final titleIndex = titles.indexWhere((t) => t.id == atendimento.id);
    if (titleIndex >= 0) {
      final title = titles[titleIndex];
      titles[titleIndex] = FloatingMarkerTitleInfo(
        title: title.title,
        id: title.id,
        color: title.color,
        latLng: latlng.LatLng(coord.latitude, coord.longitude),
        isBold: title.isBold,
        zIndex: title.zIndex,
      );
    }

    selected = selected?.copyWith(
      latClient: coord.latitude,
      lonClient: coord.longitude,
    );
  }

  /// Ícone que falhou (asset ausente, teste sem bundle) não derruba o mapa.
  Future<BitmapDescriptor> _iconOrFallback(
      Future<BitmapDescriptor> icon) async {
    try {
      return await icon;
    } catch (_) {
      return BitmapDescriptor.defaultMarker;
    }
  }

  static String _clientKey(Atendimento atendimento) {
    final code = atendimento.codePerson.trim();
    return code.isEmpty ? atendimento.corporateName : code;
  }
}
