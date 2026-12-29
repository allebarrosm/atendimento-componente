import 'package:flutter/material.dart';

import '../theme/atendimento_web_colors.dart';

/// Etiqueta de situação: verde (positivo), vermelha
/// (negativo), âmbar (atenção) ou cinza (neutro).
class AtendimentoStatusChip extends StatelessWidget {
  final String label;
  final AtendimentoStatusTone tone;
  const AtendimentoStatusChip(
    this.label, {
    super.key,
    this.tone = AtendimentoStatusTone.positive,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AtendimentoWebColors.of(context);
    // No modo escuro: fundo translúcido da cor e texto claro, em vez dos
    // tons pastel (que brilham demais sobre fundo escuro).
    if (colors.isDark) {
      final base = switch (tone) {
        AtendimentoStatusTone.positive => const Color(0xFF32D583),
        AtendimentoStatusTone.negative => const Color(0xFFF97066),
        AtendimentoStatusTone.warning => const Color(0xFFFDB022),
        AtendimentoStatusTone.neutral => colors.textSecondary,
      };
      return _chip(
        base,
        base.withValues(alpha: 0.14),
        base.withValues(alpha: 0.35),
      );
    }
    final (fg, bg, border) = switch (tone) {
      AtendimentoStatusTone.positive => (
        const Color(0xFF067647),
        const Color(0xFFECFDF3),
        const Color(0xFFABEFC6),
      ),
      AtendimentoStatusTone.negative => (
        const Color(0xFFB42318),
        const Color(0xFFFEF3F2),
        const Color(0xFFFECDCA),
      ),
      AtendimentoStatusTone.warning => (
        const Color(0xFFB54708),
        const Color(0xFFFFFAEB),
        const Color(0xFFFEDF89),
      ),
      AtendimentoStatusTone.neutral => (
        colors.textSecondary,
        const Color(0xFFF2F4F7),
        colors.border,
      ),
    };
    return _chip(fg, bg, border);
  }

  Widget _chip(Color fg, Color bg, Color border) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum AtendimentoStatusTone { positive, negative, warning, neutral }
