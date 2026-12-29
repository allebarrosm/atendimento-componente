import 'package:flutter/material.dart';

import '../../core/atendimento.dart';
import '../../core/atendimento_format.dart';
import '../../core/atendimento_situacao.dart';
import '../../core/tipo_atendimento.dart';
import '../theme/atendimento_web_colors.dart';
import 'atendimento_status_chip.dart';

/// Janela de detalhes do pino no layout Web.
///
/// Mostra as mesmas informações de `Atendimento.toViewRows`, só que
/// organizadas: nome e situação no topo, o essencial em blocos e as
/// coordenadas por último, em letra menor.
class AtendimentoInfoCard extends StatelessWidget {
  const AtendimentoInfoCard({
    super.key,
    required this.atendimento,
    required this.onClose,
  });

  final Atendimento atendimento;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = AtendimentoWebColors.of(context);
    final a = atendimento;
    final corporate = a.corporateName.trim();
    final showCorporate =
        corporate.isNotEmpty && corporate.toUpperCase() != a.displayName.toUpperCase();

    return Material(
      color: colors.surface,
      elevation: 8,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(builder: (context, constraints) {
        // Com espaço, duas colunas lado a lado: tudo aparece sem rolar.
        final wide = constraints.maxWidth >= 520;
        return ConstrainedBox(
          constraints: BoxConstraints(maxWidth: wide ? 680 : 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(colors, showCorporate ? corporate : null),
              Divider(height: 1, color: colors.border),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: wide
                      ? IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: _summary(colors)),
                              const SizedBox(width: 16),
                              Expanded(child: _details(colors)),
                            ],
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _summary(colors),
                            const SizedBox(height: 12),
                            _details(colors),
                          ],
                        ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  /// Situação, tipo e os números principais.
  Widget _summary(AtendimentoWebColors colors) {
    final a = atendimento;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chips(colors),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
              child: _tile(colors, Icons.schedule_outlined, 'Data e hora',
                  formatDateTime(a.startDate))),
          const SizedBox(width: 8),
          Expanded(
              child: _tile(colors, Icons.timer_outlined, 'Duração',
                  formatDurationLong(a.duration))),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _tile(colors, Icons.tag, 'Código cliente', a.codePerson)),
          const SizedBox(width: 8),
          Expanded(
              child:
                  _tile(colors, Icons.badge_outlined, 'CNPJ', formatDocument(a.cnpj))),
        ]),
      ],
    );
  }

  /// Endereço, representante, resultado e coordenadas.
  Widget _details(AtendimentoWebColors colors) {
    final a = atendimento;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _line(colors, Icons.place_outlined, 'Endereço', a.address.trim()),
        _line(colors, Icons.person_outline, 'Representante', a.agentName),
        _line(colors, Icons.fact_check_outlined, 'Resultado', a.descriptionService),
        _coordinates(colors),
      ],
    );
  }

  Widget _header(AtendimentoWebColors colors, String? corporate) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: colors.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.storefront_outlined,
                size: 20, color: colors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(atendimento.displayName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 15,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary)),
                if (corporate != null) ...[
                  const SizedBox(height: 2),
                  Text(corporate,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12, color: colors.textSecondary)),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Fechar',
            onPressed: onClose,
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.close,
                size: 18, color: colors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _chips(AtendimentoWebColors colors) {
    final a = atendimento;
    final situacao = a.situacao;
    final tipo = a.tipo;
    final modalidade = a.modalidade;
    final situationLabel = situacao?.label ??
        (a.descriptionSituation.trim().isEmpty ? null : a.descriptionSituation);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        if (situationLabel != null)
          AtendimentoStatusChip(situationLabel,
              tone: switch (situacao) {
                AtendimentoSituacao.visitadoComAgenda ||
                AtendimentoSituacao.visitadoSemAgenda =>
                  AtendimentoStatusTone.positive,
                AtendimentoSituacao.naoVisitadoComAgenda =>
                  AtendimentoStatusTone.negative,
                _ => AtendimentoStatusTone.neutral,
              }),
        if (tipo != null)
          AtendimentoStatusChip(tipo.label,
              tone: tipo == TipoAtendimento.venda
                  ? AtendimentoStatusTone.positive
                  : AtendimentoStatusTone.negative),
        if (modalidade != null)
          AtendimentoStatusChip(modalidade.label, tone: AtendimentoStatusTone.neutral),
        if (a.isFarAway)
          const AtendimentoStatusChip('Fora do cliente',
              tone: AtendimentoStatusTone.warning),
      ],
    );
  }

  Widget _tile(AtendimentoWebColors colors, IconData icon, String label, String? value) {
    final empty = value == null || value.trim().isEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 13, color: colors.textTertiary),
            const SizedBox(width: 4),
            Flexible(
              child: Text(label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 11, color: colors.textSecondary)),
            ),
          ]),
          const SizedBox(height: 3),
          Text(empty ? '—' : value.trim(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color:
                      empty ? colors.textTertiary : colors.textPrimary)),
        ],
      ),
    );
  }

  Widget _line(AtendimentoWebColors colors, IconData icon, String label, String? value) {
    final empty = value == null || value.trim().isEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 16, color: colors.textTertiary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 11, color: colors.textSecondary)),
                const SizedBox(height: 2),
                SelectableText(empty ? 'Não informado' : value.trim(),
                    style: TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        fontStyle: empty ? FontStyle.italic : null,
                        color: empty
                            ? colors.textTertiary
                            : colors.textPrimary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _coordinates(AtendimentoWebColors colors) {
    final a = atendimento;
    String pair(double? lat, double? lon) =>
        lat == null || lon == null ? '—' : '$lat, $lon';
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('COORDENADAS',
              style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 0.6,
                  fontWeight: FontWeight.w600,
                  color: colors.textTertiary)),
          const SizedBox(height: 6),
          _coord(colors, 'Cliente', pair(a.latClient, a.lonClient)),
          const SizedBox(height: 4),
          _coord(colors, 'Atendimento', pair(a.latService, a.lonService)),
        ],
      ),
    );
  }

  Widget _coord(AtendimentoWebColors colors, String label, String value) {
    return Row(
      children: [
        SizedBox(
          width: 84,
          child: Text(label,
              style: TextStyle(
                  fontSize: 12, color: colors.textSecondary)),
        ),
        Expanded(
          child: SelectableText(value,
              style: TextStyle(
                  fontSize: 12,
                  color: colors.textPrimary,
                  fontFeatures: [FontFeature.tabularFigures()])),
        ),
      ],
    );
  }
}
