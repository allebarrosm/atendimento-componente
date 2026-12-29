import 'package:flutter/material.dart';

import '../../core/atendimento_filter.dart';
import '../../core/atendimento_situacao.dart';
import '../../core/modalidade.dart';
import '../theme/atendimento_theme.dart';
import 'atendimento_web_panel.dart';

/// Legenda com os 7 interruptores do mapa, embaixo do mapa no Web.
///
/// Cada item é uma pílula que mostra/esconde aquele tipo de pino; as pílulas
/// descem de linha quando não cabem na largura.
class AtendimentoLegendBar extends StatelessWidget {
  const AtendimentoLegendBar({
    super.key,
    required this.filter,
    required this.onToggleSwitch,
  });

  final AtendimentoFilter filter;

  /// Recebe o mesmo identificador de switch dos apps (1..7).
  final void Function(int switchValue, bool value) onToggleSwitch;

  @override
  Widget build(BuildContext context) {
    return AtendimentoWebLegend(
      items: [
        _item(
          AtendimentoTheme.assetForSituation(
            AtendimentoSituacao.visitadoComAgenda,
          ),
          'Agendado e atendido',
          filter.showCheckAndService,
          1,
        ),
        _item(
          AtendimentoTheme.assetForSituation(
            AtendimentoSituacao.naoVisitadoComAgenda,
          ),
          'Agendado e não atendido',
          filter.showCheckAndNotService,
          2,
        ),
        _item(
          AtendimentoTheme.assetForSituation(
            AtendimentoSituacao.naoVisitadoSemAgenda,
          ),
          'Sem agenda',
          filter.showServices,
          3,
        ),
        _item(
          AtendimentoTheme.assetForSituation(
            AtendimentoSituacao.visitadoSemAgenda,
          ),
          'Sem agenda e atendido',
          filter.showNotCheckAndService,
          4,
        ),
        _item(
          AtendimentoTheme.assetForModality(Modalidade.presencial),
          'Presencial',
          filter.showInPerson,
          5,
        ),
        _item(
          AtendimentoTheme.assetForModality(Modalidade.remoto),
          'Remoto',
          filter.showRemote,
          6,
        ),
        _item(
          AtendimentoTheme.assetForModality(
            Modalidade.presencial,
            farAway: true,
          ),
          'Presencial fora do cliente',
          filter.showInPersonFarAway,
          7,
        ),
      ],
    );
  }

  Widget _item(String asset, String label, bool value, int switchValue) {
    return AtendimentoWebLegendItem(
      asset: asset,
      label: label,
      selected: value,
      onChanged: (newValue) => onToggleSwitch(switchValue, newValue),
    );
  }
}
