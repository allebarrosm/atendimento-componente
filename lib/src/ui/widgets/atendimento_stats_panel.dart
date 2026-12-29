import 'package:flutter/material.dart';

import '../../core/atendimento_format.dart';
import '../../core/atendimento_statistics.dart';
import '../theme/atendimento_theme.dart';
import 'atendimento_web_panel.dart';

/// Painel lateral do Web: seletor Mapa/Grade, totais, agenda e as opções do
/// mapa, com o mesmo visual da Consulta de Atendimento do BackOffice.
///
/// Precisa de altura limitada: os números rolam e as opções ficam fixas
/// embaixo.
class AtendimentoStatsPanel extends StatelessWidget {
  const AtendimentoStatsPanel({
    super.key,
    required this.statistics,
    required this.counters,
    required this.isMap,
    required this.showClient,
    required this.onToggleMap,
    required this.onShowClient,
    this.loading = false,
    this.width = 232,
  });

  final AtendimentoStatistics? statistics;
  final AtendimentoCounters counters;

  final bool isMap;
  final bool showClient;

  final VoidCallback onToggleMap;
  final void Function(bool value) onShowClient;

  /// Consulta em andamento. Enquanto os totais não chegam aparece "…" em vez
  /// de um 0 enganoso.
  final bool loading;

  final double width;

  @override
  Widget build(BuildContext context) {
    final stats = statistics ?? AtendimentoStatistics.empty;
    final primary = Theme.of(context).colorScheme.primary;
    final waiting = loading && statistics == null;
    String count(int value) => waiting ? '…' : formatCount(value);
    // Na agenda o zero quer dizer "sem agenda carregada".
    String? agenda(int value) => value == 0 ? null : formatCount(value);

    return SizedBox(
      width: width,
      child: AtendimentoWebPanel(
        items: [
          AtendimentoWebViewToggle(
            isMap: isMap,
            onChanged: (_) => onToggleMap(),
          ),
          AtendimentoWebSection(
            title: 'Atendimentos',
            children: [
              AtendimentoWebMetric(
                label: 'Total',
                value: count(stats.grandTotal),
                icon: Icons.handshake_outlined,
                color: primary,
                highlight: true,
              ),
              AtendimentoWebMetric(
                label: 'Vendas',
                value: count(stats.totalSales),
                icon: Icons.thumb_up_alt_outlined,
                color: AtendimentoTheme.green,
              ),
              AtendimentoWebMetric(
                label: 'Sem vendas',
                value: count(stats.totalNoSales),
                icon: Icons.thumb_down_alt_outlined,
                color: AtendimentoTheme.red,
              ),
              AtendimentoWebMetric(
                label: 'Orçamento',
                value: count(stats.totalBudget),
                icon: Icons.description_outlined,
                color: AtendimentoTheme.blue,
              ),
              AtendimentoWebMetric(
                label: 'Presencial',
                value: count(stats.totalOnsite),
                icon: Icons.person_outline,
                color: AtendimentoTheme.blue,
              ),
              AtendimentoWebMetric(
                label: 'Remotas',
                value: count(stats.totalRemote),
                icon: Icons.settings_remote_outlined,
                color: AtendimentoTheme.blue,
              ),
            ],
          ),
          AtendimentoWebSection(
            title: 'Agenda',
            children: [
              Row(
                children: [
                  Expanded(
                    child: AtendimentoWebMiniStat(
                      label: 'Agendados',
                      value: agenda(counters.scheduled),
                      color: primary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: AtendimentoWebMiniStat(
                      label: 'Atendidos',
                      value: agenda(counters.visited),
                      color: AtendimentoTheme.green,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: AtendimentoWebMiniStat(
                      label: 'Não atend.',
                      tooltip: 'Não atendidos',
                      value: agenda(counters.notVisited),
                      color: AtendimentoTheme.red,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
        footer: [
          AtendimentoWebSection(
            title: 'Exibir no mapa',
            children: [
              AtendimentoWebOption(
                label: 'Nome do cliente',
                value: showClient,
                onChanged: onShowClient,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
