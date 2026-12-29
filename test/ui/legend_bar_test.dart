import 'package:atendimento/atendimento.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpLegend(
    WidgetTester tester,
    double width, {
    AtendimentoFilter filter = const AtendimentoFilter(),
    void Function(int, bool)? onToggle,
  }) async {
    // dpr 1 para a largura lógica ser exatamente a pedida.
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = Size(width, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: AtendimentoLegendBar(
              filter: filter,
              onToggleSwitch: onToggle ?? (_, __) {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  const labels = [
    'Agendado e atendido',
    'Agendado e não atendido',
    'Sem agenda',
    'Sem agenda e atendido',
    'Presencial',
    'Remoto',
    'Presencial fora do cliente',
  ];

  testWidgets('cada pílula aciona o seu interruptor (1..7)', (tester) async {
    final calls = <(int, bool)>[];
    const filter = AtendimentoFilter();
    await pumpLegend(tester, 1600,
        filter: filter, onToggle: (id, value) => calls.add((id, value)));

    for (final label in labels) {
      await tester.tap(find.text(label));
    }

    expect(calls, [
      (1, !filter.showCheckAndService),
      (2, !filter.showCheckAndNotService),
      (3, !filter.showServices),
      (4, !filter.showNotCheckAndService),
      (5, !filter.showInPerson),
      (6, !filter.showRemote),
      (7, !filter.showInPersonFarAway),
    ]);
  });

  testWidgets('diminuindo a janela as pílulas descem, sem estourar',
      (tester) async {
    for (final width in <double>[1600, 900, 640, 480, 360]) {
      await pumpLegend(tester, width);

      expect(tester.takeException(), isNull,
          reason: 'estourou o layout em $width px');
      final items = find.byType(AtendimentoWebLegendItem);
      expect(items, findsNWidgets(7));
      for (var i = 0; i < 7; i++) {
        expect(tester.getRect(items.at(i)).right, lessThanOrEqualTo(width),
            reason: 'item $i saiu da legenda em $width px');
      }
    }
  });
}
