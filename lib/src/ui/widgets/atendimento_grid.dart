import 'package:flutter/material.dart';

import '../../core/atendimento.dart';
import '../../core/atendimento_format.dart';
import '../store/atendimento_marker_factory.dart';
import '../theme/atendimento_web_colors.dart';

/// Grade do Web — mesmas colunas do `ServiceDataSource` do BackOffice.
class AtendimentoGrid extends StatelessWidget {
  const AtendimentoGrid({
    super.key,
    required this.rows,
    this.onRowTap,
    this.onLoadMore,
    this.loadingMore = false,
    this.emptyMessage = '',
  });

  final List<Atendimento> rows;
  final void Function(Atendimento atendimento)? onRowTap;

  final VoidCallback? onLoadMore;
  final bool loadingMore;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      // Sem linhas não exibimos nada (nem mensagem de vazio).
      if (emptyMessage.isEmpty) return const SizedBox.shrink();
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(emptyMessage, textAlign: TextAlign.center),
        ),
      );
    }

    final colors = AtendimentoWebColors.of(context);

    // Ocupa a largura toda quando sobra espaço; se não cabe, rola para o lado.
    return ColoredBox(
      color: colors.surface,
      child: LayoutBuilder(
        builder: (context, constraints) => Scrollbar(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: DataTable(
                  showCheckboxColumn: false,
                  headingRowHeight: 48,
                  dataRowMinHeight: 48,
                  dataRowMaxHeight: 48,
                  columnSpacing: 24,
                  dividerThickness: 1,
                  headingRowColor: WidgetStatePropertyAll(colors.surfaceSunken),
                  dataRowColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.hovered)
                        ? colors.primarySoft.withValues(alpha: 0.6)
                        : null,
                  ),
                  headingTextStyle: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                  dataTextStyle:
                      TextStyle(fontSize: 13, color: colors.textPrimary),
                  columns: [
                    for (final title in _columns)
                      DataColumn(label: Text(title)),
                  ],
                  rows: [
                    for (final atendimento in rows)
                      DataRow(
                        onSelectChanged: onRowTap == null
                            ? null
                            : (_) => onRowTap!(atendimento),
                        cells: [
                          for (final value in _values(atendimento))
                            DataCell(_cell(value, colors)),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static const _columns = [
    'Data',
    'Representante',
    'Razão Social',
    'Fantasia',
    'CNPJ',
    'Endereço',
    'Modalidade',
    'Resultado',
    'Observação',
    'Situação',
    'Duração',
  ];

  static List<String?> _values(Atendimento a) => [
        a.startDateText,
        a.agentName,
        a.corporateName,
        a.fantasy,
        formatDocument(a.cnpj),
        a.address,
        modalityLabel(a),
        a.descriptionService,
        a.observation,
        a.descriptionSituation,
        a.durationText,
      ];

  /// Vazio vira "—"; texto longo é cortado e aparece inteiro na dica.
  static Widget _cell(String? value, AtendimentoWebColors colors) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return Text('—', style: TextStyle(color: colors.textTertiary));
    }
    final content = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280),
      child: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis),
    );
    if (text.length <= 30) return content;
    return Tooltip(
      message: text,
      waitDuration: const Duration(milliseconds: 500),
      child: content,
    );
  }
}
