import 'package:atendimento/atendimento.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fixtures.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(1280, 720),
    Brightness brightness = Brightness.light,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF8C01),
          brightness: brightness,
        ),
      ),
      home: Scaffold(body: child),
    ));
    await tester.pump();
  }

  Widget panel({
    AtendimentoStatistics? statistics,
    bool loading = false,
    VoidCallback? onToggleMap,
  }) =>
      Align(
        alignment: Alignment.topRight,
        child: AtendimentoStatsPanel(
          statistics: statistics,
          counters: const AtendimentoCounters(
              scheduled: 0, visited: 0, notVisited: 0),
          isMap: true,
          showClient: false,
          loading: loading,
          onToggleMap: onToggleMap ?? () {},
          onShowClient: (_) {},
        ),
      );

  testWidgets('painel: "…" esperando os totais e "—" na agenda vazia',
      (tester) async {
    await pump(tester, panel(loading: true));
    expect(find.text('…'), findsNWidgets(6));
    expect(find.text('—'), findsNWidgets(3));

    await pump(
      tester,
      panel(
        loading: true,
        statistics: const AtendimentoStatistics(
          grandTotal: 1200,
          totalSales: 900,
          totalNoSales: 300,
          totalBudget: 150,
          totalOnsite: 800,
          totalRemote: 400,
        ),
      ),
    );
    expect(find.text('…'), findsNothing);
    expect(find.text('1.200'), findsOneWidget);
  });

  testWidgets('painel: tocar em Grade alterna; na opção ativa não faz nada',
      (tester) async {
    var toggles = 0;
    await pump(tester, panel(onToggleMap: () => toggles++));
    await tester.tap(find.text('Mapa'));
    expect(toggles, 0);
    await tester.tap(find.text('Grade'));
    expect(toggles, 1);
  });

  testWidgets('janela de detalhes mostra os dados e fecha, larga ou estreita',
      (tester) async {
    final atendimento = Atendimento.fromJson(atendimentoJson(id: 1));
    for (final size in const [Size(1000, 700), Size(340, 700)]) {
      var closed = false;
      await pump(
        tester,
        Align(
          alignment: Alignment.topLeft,
          child: AtendimentoInfoCard(
            atendimento: atendimento,
            onClose: () => closed = true,
          ),
        ),
        size: size,
      );
      expect(tester.takeException(), isNull, reason: '$size');
      expect(find.text('Cliente Um'), findsOneWidget);
      expect(find.text('Rua Um, 10'), findsOneWidget);
      expect(find.text('COORDENADAS'), findsOneWidget);
      await tester.tap(find.byTooltip('Fechar'));
      expect(closed, isTrue);
    }
  });

  testWidgets('cores acompanham o tema claro e o escuro', (tester) async {
    for (final brightness in Brightness.values) {
      await pump(tester, panel(), brightness: brightness);
      await tester.pumpAndSettle(); // a troca de tema é animada
      final context = tester.element(find.byType(AtendimentoStatsPanel));
      final colors = AtendimentoWebColors.of(context);
      final scheme = Theme.of(context).colorScheme;
      expect(colors.isDark, brightness == Brightness.dark);
      expect(colors.primary, scheme.primary);
      expect(colors.surface, scheme.surface);
    }
  });

  testWidgets('grade: 11 colunas, vazio como "—" e toque na linha',
      (tester) async {
    final atendimento = Atendimento.fromJson(
      atendimentoJson(id: 1)..['ObservacaoAtendimento'] = null,
    );
    Atendimento? tapped;
    await pump(
      tester,
      AtendimentoGrid(rows: [atendimento], onRowTap: (a) => tapped = a),
    );
    expect(tester.widget<DataTable>(find.byType(DataTable)).columns,
        hasLength(11));
    expect(find.text('—'), findsWidgets);
    await tester.tap(find.text(atendimento.startDateText));
    expect(tapped, same(atendimento));
    expect(tester.takeException(), isNull);
  });
}
