/// Filtro "Atendimento" da consulta de atendimentos.
///
/// O valor é obrigatório no combo-box (o primeiro item é o padrão) e é
/// enviado para `LstClienteAtendimento/GetAtendimentos`.
enum AtendimentoFiltro {
  todosClientes('Todos os clientes'),
  clientesAtendidos('Clientes atendidos'),
  clientesNaoAtendidos('Clientes não atendidos'),
  agendamentosAtendidos('Agendamentos atendidos'),
  agendamentosNaoAtendidos('Agendamentos não atendidos'),
  todosAgendamentos('Todos os agendamentos');

  const AtendimentoFiltro(this.label);

  /// Rótulo exibido no combo-box.
  final String label;

  /// Posição do filtro na lista (0 = "Todos os clientes").
  int get value => index;

  static const todos = todosClientes;
  static const todosOsClientes = todosClientes;
  static const atendidos = clientesAtendidos;
  static const naoAtendidos = clientesNaoAtendidos;
  static const todosOsAgendamentos = todosAgendamentos;

  static AtendimentoFiltro fromLabel(String? label) {
    if (label == null) return AtendimentoFiltro.todosClientes;
    final normalized = label.trim().toLowerCase();
    for (final value in values) {
      if (value.label.toLowerCase() == normalized) return value;
    }
    return AtendimentoFiltro.todosClientes;
  }

  static AtendimentoFiltro fromValue(int? value) {
    if (value == null || value < 0 || value >= values.length) {
      return AtendimentoFiltro.todosClientes;
    }
    return values[value];
  }
}

/// Nomes alternativos para o mesmo filtro (usados por versões anteriores do
/// componente).
typedef AtendimentosFiltro = AtendimentoFiltro;
typedef FiltroAtendimento = AtendimentoFiltro;
typedef TipoFiltroAtendimento = AtendimentoFiltro;
