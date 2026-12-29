# Changelog

## 0.1.0 — 2025-11-25

Primeira versão: componente de Atendimento compartilhado entre Gestão e
BackOffice.

### Núcleo
- `Atendimento` canônico com as 29 chaves de `LstClienteAtendimento/GetOData`,
  `fromJson`/`toJson`, `copyWith` e coordenadas normalizadas (`GeoPoint`).
- `AtendimentoSituacao` (4 situações), `Modalidade` (presencial/remoto) e
  `TipoAtendimento` (venda+não venda) — fim das strings mágicas.
- `AtendimentoFilter` com os mesmos 7 interruptores dos apps (ids 1..7) e
  regra única: situação **e** modalidade.
- `AtendimentoCounters` (agenda/atendidos/não atendidos) e
  `AtendimentoStatistics`.
- `AtendimentoQuery` (OData `$filter`/`$orderby`/`skip`/`top`, parâmetros de
  clientes e estatísticas, escape de apóstrofo).
- Formatação de data, duração, CNPJ/CPF e milhar sem `intl`.

### Dados
- `AtendimentoApi` (contrato de transporte) e `AtendimentoResponse`.
- `AtendimentoRepository`: paginação, clientes sem atendimento na 1ª página,
  geocodificação opcional, deslocamento de atendimento remoto e espalhamento
  determinístico de pinos no mesmo ponto.
- `saveClientCoordinate` (`POST /api/endereco/cordenadas`).

### Interface
- `AtendimentoStore` (MobX): filtro, páginas, marcadores, polylines, títulos,
  seleção, contadores e edição de coordenada.
- `AtendimentoBody` com dois layouts: Android = Gestão (mapa + cabeçalho +
  cards + filtros inferiores) e Web = BackOffice (mapa/grade + painel lateral).
- `AtendimentoFilterPanel`, `AtendimentoCard`, `AtendimentoStatsPanel`,
  `AtendimentoGrid`, `AtendimentoLegend` e `CoordinateEditorBar`.
- Alteração de coordenada **somente no Web** (`enableCoordinateEditing`), com
  arrastar do pino, geocodificação por endereço e salvar/cancelar.
- Mapa reaproveitado do pacote `roteiro` (`RoteiroMap`, `InfoWindow`,
  `DetailsCard`).

### Qualidade
- 68 testes (núcleo, repositório, store e fábrica de títulos).
- `flutter analyze` limpo.
- `flutter build web` do `example` OK.

## 0.1.1 — 2025-11-25

Ajustes de layout para ficar idêntico ao BackOffice no Web.

### Web
- Barra de legenda/filtros embaixo do mapa com os 7 checkboxes (ícone + rótulo),
  no lugar do painel sobreposto.
- Painel lateral no estilo do BackOffice: botão **Grid/Mapa** branco com borda
  preta (56px), cards brancos com borda preta e ícones nas cores do app.
- Pílulas **Satélite** e **StreetView** no topo do mapa.
- **Alteração de coordenada sempre ativa** (sem botão/switch): arrastar o pino
  abre a barra de endereço/coordenada com Salvar/Cancelar. No Android continua
  sempre inativa.
- O mapa **não sai mais da tela** ao aplicar um filtro: o carregamento virou uma
  faixa de progresso no topo.

### Correções
- Pinos de cliente mantêm o ícone da situação no modo de edição; só o cliente
  em edição usa o ícone de alvo.

### 0.1.1 (ajuste)

- Legenda inferior em grade: quatro colunas de mesma largura com os checkboxes
  alinhados (mesmo x por coluna e mesmo y por linha), independente do tamanho do
  rótulo.

- Removida a faixa laranja de carregamento do topo do mapa (o mapa já não sai
  da tela ao filtrar; a atualização acontece sem barra).

## 0.1.2 — 2025-11-25

Ajustes do mobile.

- Cards de indicadores no mobile iguais aos do Gestão: duas caixas com borda,
  "Clientes" com seta para expandir/recolher, "Agendados/Sem Vendas/Orçamento/
  Presencial/Remoto" e a caixa de agenda (Agenda/Atendidos/Não Atendidos), com
  os mesmos ícones/cores e valores com separador de milhar.
- `AtendimentoBody` ganhou `showFilterButton` (default `true`). O Gestão passa
  `false` e abre os interruptores pelo atalho da barra superior, que agora
  funciona também sobre o mapa.

## 0.1.3 — 2025-11-25

- Cards de indicadores do mobile idênticos ao Gestão: rótulo no estilo
  `bodySmall` (itálico, 13, branco herdado), valor no estilo `titleMedium`
  (14, peso normal), ícone na cor primária do tema, borda preta, largura de
  rótulo 92 e os mesmos paddings do `InformationViewWithMap`.

## 0.1.4 — 2025-11-25

- O botão de filtros do mapa (três traços) saiu da visão normal no mobile: lá o
  atalho é o da barra do app. Ele aparece só na **tela cheia**, que passou a ser
  desenhada pelo pacote (mapa com câmera própria, botão de fechar e o filtro
  abrindo em bottom sheet).

## 0.1.5 — 2025-11-25

- Sem atendimentos, a tela não exibe mais a mensagem "Selecione as opções no
  filtro para exibir os atendimentos": lista e grade ficam simplesmente vazias.

## 0.1.6 — 2025-11-25

- Pinos do mapa no mobile: o do cliente (situação) passou de 25 para 30px e o
  do atendimento (presencial/remoto/fora do cliente) de 25 para 22px. Como o
  pino do atendimento é desenhado por cima, menorzinho ele deixa o de trás
  visível. No Web os tamanhos continuam 25/25.

## 0.1.7 — 2025-11-25

- Card do rodapé do mapa igual ao Gestão/BackOffice: `AtendimentoStreetViewCard`
  (450x200) com fechar no topo à direita e **miniatura** do panorama (150x100)
  com a etiqueta "Street View"; tocar na miniatura entra no Street View. Sem
  panorama, fica o mesmo quadro vazio do app.

## 0.1.8 — 2025-11-25

- Tamanho dos pinos no mobile: cliente **66px** e atendimento (presencial/
  remoto/fora do cliente) **50px**. No Web seguem 25/25.

## 0.1.9 — 2025-11-25

- Novo filtro **Agendamentos** (`AgendamentosFiltro`): "Vazio", "Atendidos" e
  "Não Atendidos". Ele decide quais endpoints a consulta chama:
  - "Vazio" (padrão) → `GetOData` + `GetClientesSemAtendimento` (como antes);
  - "Atendidos" → só `GetOData`;
  - "Não Atendidos" → só `GetClientesSemAtendimento` (a API 06.22.0419 já traz
    exatamente os clientes não atendidos), sem paginação.
- No modo "Não Atendidos" o interruptor "Cliente sem agenda" é ligado
  automaticamente para a lista/mapa não virem vazios.
- Clientes sem atendimento (id 0) não são mais deduplicados na lista.

## 0.1.10 — 2025-11-25

- Consulta mais rápida: `GetOData` e `GetClientesSemAtendimento` agora saem em
  **paralelo** e a tela vai sendo plotada conforme cada parte chega — os
  atendimentos aparecem antes dos clientes sem atendimento (que costumam ser a
  chamada mais demorada).
- No modo "Vazio" o `GetClientesSemAtendimento` continua sendo chamado junto com
  o `GetOData`, e agora basta ter período (representante é opcional).
- `AtendimentoRepository.fetchClientsWithoutService` público para o store
  disparar essa busca em paralelo.

## 0.1.11 — 2025-11-25

- `GetClientesSemAtendimento` passa a ser chamado sempre que houver período,
  inclusive no modo "Vazio" e sem representante selecionado.

## 0.1.12 — 2025-11-25

Correções encontradas ao conferir o retorno real de `GetClientesSemAtendimento`
(22 clientes × 25 dias = 550 linhas, todas `NaoVisitadoSemAgenda`).

- **"Vazio" mostrava 0**: o endpoint era chamado, mas as linhas ficavam fora do
  mapa/grade porque o interruptor "Cliente sem agenda" nascia desligado. Agora o
  `load` liga o interruptor também no modo "Vazio" (em "Atendidos" ele continua
  como o usuário deixou).
- **A grade sumia com 24 dos 25 dias de cada cliente**: `rows` deduplicava pelo
  `Id`, que em `GetClientesSemAtendimento` é o id do cliente, repetido em todos
  os dias. A deduplicação passou a ser por atendimento (id + cliente + data/hora)
  e só remove duplicata de paginação: 22 clientes × 25 dias = 550 linhas na
  grade, e um pino por cliente (22) no mapa.
- Testes com a fixture real (`test/support/clientes_sem_atendimento.dart`):
  550 linhas carregadas, coordenadas com espaço no fim sendo lidas, "Vazio" e
  "Não Atendidos" com 550 linhas/22 pinos, "Atendidos" sem chamar o endpoint.
  92 testes no total.

## 0.1.13 — 2025-11-25

- O interruptor **"Cliente sem agenda"** volta a nascer **desmarcado** em todas
  as cargas, inclusive no modo "Vazio". As linhas de
  `GetClientesSemAtendimento` continuam sendo carregadas (e contam em
  `clients`), mas só entram no mapa/grade quando o usuário marca o interruptor.
  A única exceção continua sendo o filtro "Não Atendidos", que liga o
  interruptor sozinho porque ali a lista inteira é de clientes sem agenda.
- A grade segue com uma linha por dia (550 na fixture real) e o mapa com um
  pino por cliente (22) quando o interruptor está ligado.
- 93 testes.

## 0.1.14 — 2025-11-25

- Ao trocar o filtro **Agendamentos** de "Não Atendidos" para **"Vazio"** ou
  **"Atendidos"**, o interruptor **"Cliente sem agenda"** é desmarcado
  automaticamente — ele tinha sido ligado pelo próprio "Não Atendidos". A
  escolha manual do usuário em "Vazio"/"Atendidos" continua preservada.
- 95 testes.

## 0.1.15 — 2025-11-25

- Miniatura do card de Street View no **Web** sem a UI padrão do Google
  (endereço, zoom, links e fullscreen), que cobria a foto de 150x100 e
  aparecia cortada. Agora o card mostra só o panorama + a etiqueta
  "Street View"; tocar continua abrindo o panorama em tela cheia, com os
  controles.
- Requer `roteiro` 0.2.2 (`RoteiroStreetViewRequest.showControls`).
- 95 testes.

## 0.1.16 — 2025-11-25

- **Removido o card de Street View** do rodapé do mapa (Web e mobile). O
  panorama agora abre só pelo botão de Street View:
  - **Web**: pílula "StreetView" ao lado de "Satélite" — **cinza** (sem ação)
    enquanto nenhum ponto está selecionado, **branca** com um ponto
    selecionado e **escura** com o panorama aberto (tocar nela fecha);
  - com o panorama aberto a pílula "Satélite/Mapa" e a barra de legenda
    desaparecem, deixando o panorama inteiro;
  - **mobile**: continua o botão circular de Street View do mapa, que aparece
    quando há ponto selecionado (o card também saiu de lá).
- `AtendimentoStreetViewCard` foi removido (widget, export e teste).
- 94 testes.

## 0.1.17 — 2025-11-25

- Street View abre na **coordenada do pino clicado**, como no BackOffice: o
  `select` passou a receber a posição do marcador tocado (atendimento ou
  cliente). Antes ele sempre preferia a coordenada do cliente, então clicar no
  pino do atendimento abria o panorama no endereço do cliente.
- Selecionando pela grade/lista (sem pino), usa a coordenada do atendimento e,
  na falta dela, a do cliente.
- Ao trocar para a grade o panorama é fechado — ao voltar para o mapa ele não
  reaparece na coordenada antiga.
- 97 testes.

## 0.1.18 — 2025-11-26

- Corrige o crash no Android `Unknown marker ID "..." in onTap` ao tocar num
  pino: o agrupamento por zoom do `roteiro` remove marcadores da lista visível
  a cada mudança de câmera, e o toque chegava com um id que já não existia.
  O Atendimento passou a usar `clustering: false` — todos os pontos filtrados
  ficam plotados (no Web já era assim) e o toque sempre encontra o marcador.
- 97 testes.

## 0.1.19 — 2025-11-26

- O card de Street View volta **só no mobile** (no Web continua sem card,
  abrindo pela pílula ao lado de "Satélite").
- Fechar a janela de detalhes (X ou toque no mapa) não tira mais a seleção: o
  card continua no rodapé, como no Gestão antigo. Quem limpa a seleção é o X do
  card.
- No mobile o botão de **tela cheia** passou para o **canto inferior direito**;
  o topo direito fica só com os botões de satélite/Street View do mapa.
- 99 testes.

## 0.1.20 — 2025-11-26

- No **mobile** o mapa não mostra mais a janela de detalhes do pino (o card
  escuro com Data/Cliente/CNPJ/Endereço). O ponto selecionado exibe apenas o
  card de Street View no rodapé. No Web a janela de detalhes continua.
- 99 testes.

## 0.1.21 — 2025-11-26

- Filtro **Agendamentos** no mobile: o Gestão escreve o modo direto no store
  antes de chamar `load` (sem `agendamentosFilter`), então o store comparava o
  valor com ele mesmo e não detectava a saída de "Não Atendidos" — o
  interruptor "Cliente sem agenda" continuava ligado em "Vazio"/"Atendidos" e
  o filtro parecia não responder. A troca agora é medida contra o último modo
  **carregado**, igual ao Web.
- 100 testes.

## 0.1.22 — 2025-11-26

- O interruptor **"Alterar coordenadas"** voltou ao painel lateral do Web
  (BackOffice), como no app antigo. Ele nasce **desligado** e liga/desliga o
  modo de arrastar o pino; no Android o interruptor não aparece.
- `AtendimentoStatsPanel` recebeu `canEditCoordinate`, `coordinateEditing` e
  `onToggleCoordinateEditing`.
- 100 testes.

## 0.1.23 — 2025-11-26

- O interruptor "Alterar coordenadas" saiu do painel lateral: ele nunca existiu
  no BackOffice antigo. Quem liga o modo é o botão **"Alterar coordenadas"** do
  cabeçalho do app, chamando `store.setCoordinateEditing`. No Web o store
  continua nascendo com `coordinateEditing = false`.
- 100 testes.

## 0.1.24 — 2025-11-26

- Ao ligar o modo de alteração de coordenada (botão "Alterar coordenadas"),
  **todos os pinos de cliente viram o ícone de alvo** (como no BackOffice
  antigo) e ficam arrastáveis. Antes só o pino em edição trocava de ícone, e
  o mapa parecia não reagir ao botão.
- 101 testes.

## 0.1.25 — 2025-11-26

- Web: o **card de confirmação** da alteração de coordenada voltou no desenho do
  BackOffice antigo — panorama à esquerda, dados do cliente (nome, endereço e
  coordenada) à direita e o botão **Mudar Coordenada**, que vira **Confirmar
  mudança** quando a coordenada muda. O X cancela a edição.
- Tocar no pino do cliente com o modo ligado já abre o card (não precisa
  arrastar); a janela de detalhes fica escondida durante a edição.
- `AtendimentoStreetViewPreview` extraído: a mesma miniatura é usada pelo card
  do mobile e pelo card de confirmação do Web.
- `CoordinateEditorBar` removido (substituído pelo card).
- 103 testes.

## 0.1.26 — 2025-11-26

- O panorama do card de confirmação usa a coordenada **do cliente** (a que está
  sendo alterada), e não a do atendimento.
- 103 testes.

## 0.1.27 — 2025-11-26

- Pino do cliente no modo de alteração: fica **vermelho** enquanto é arrastado
  e volta ao **alvo azul** ao soltar, como no BackOffice antigo.
- 104 testes.

## 0.1.28 — 2025-11-26

- O botão do card de confirmação é sempre **"Mudar Coordenada"** (nunca
  "Confirmar mudança"), com texto **branco**, formato pílula e centralizado;
  quando a coordenada já foi alterada (endereço ou arrasto) ele grava a
  mudança, senão abre o diálogo do novo endereço.
- 104 testes.

## 0.1.29 — 2025-11-26

- `AtendimentoRepository.fetchStatistics` não chama a API quando ainda não há
  período (filtro não aplicado). A resposta de erro virava o toast
  "Ocorreu um erro. ()" no BackOffice.
- 105 testes.

## 0.1.30 — 2025-11-26

- Legenda do mapa no Web refeita com `Wrap`: itens compactos (ícone + rótulo +
  checkbox logo em seguida, sem o espaço grande que empurrava o checkbox para
  a outra ponta) e responsiva — quando a janela diminui os itens quebram para
  a linha de baixo em vez de sair da tela.
- 106 testes.

## 0.1.31 — 2025-11-26

- Legenda do mapa volta ao layout do BackOffice: **4 colunas alinhadas**
  (duas linhas de itens) e agora **responsiva** — com a janela menor o número
  de colunas cai (4 → 3 → 2 → 1) e os itens descem de linha, sem sair da tela.
- 106 testes.

## 0.1.32 — 2025-11-26

- Legenda: o checkbox passou para o **início** de cada linha. Ele continua
  alinhado na coluna e o rótulo fica logo em seguida, sem o vão que o
  `Expanded` abria nos rótulos curtos.
- 106 testes.

## 0.1.33 — 2025-11-26

- Legenda volta com o checkbox do lado direito de cada linha (como no
  BackOffice), mantendo as 4 colunas alinhadas e a responsividade
  (4 → 3 → 2 → 1 colunas conforme a janela diminui).
- 106 testes.

## 0.1.34 — 2026-12-16

- Filtro **Agendamentos** removido e substituído pelo filtro **Atendimento**
  com as opções "Todos os clientes" (padrão), "Clientes atendidos", "Clientes
  não atendidos", "Agendamentos atendidos", "Agendamentos não atendidos" e
  "Todos os agendamentos".
- A consulta de atendimentos passou a usar apenas o novo endpoint
  `LstClienteAtendimento/GetAtendimentos`, com os filtros como parâmetros e
  paginação incrementando a página até o retorno vazio. As chamadas a
  `GetOData` e `GetClientesSemAtendimento` foram removidas do componente.
- 109 testes.

## 0.1.35 — 2026-12-16

- Paginação de `GetAtendimentos` ajustada para o contrato da API:
  `numberPage` inicia em `0` e `maximumRows` é enviado como `100`.

## 0.1.36 — 2026-12-16

- `numberPage` do `GetAtendimentos` passa a iniciar em `1` (a API rejeitava a
  página `0` com "Número da página inválido"). `maximumRows` continua `100`.

## 0.1.37 — 2026-12-28

- Páginas em paralelo: novo parâmetro `parallelPages` (padrão 3) no
  `AtendimentoStore`. A primeira página é pedida sozinha; se vier cheia, até
  3 são pedidas ao mesmo tempo e entregues ao mapa na ordem.
  `parallelPages: 1` mantém o comportamento antigo.
- Estatísticas aparecem assim que chegam, sem esperar a última página.
  Durante a carga `statistics` fica `null`.
- `roteiro` atualizado para 0.2.3 (sair da tela cheia por botão ou Esc).

## 0.1.38 — 2026-12-29

Layout Web com o visual atual da Consulta de Atendimento do BackOffice
(3.0.0+21). O layout mobile (Gestão) não muda.

- Mapa/grade em moldura arredondada, painel lateral com seletor
  **Mapa | Grade**, totais, agenda e "Nome do cliente" fixo no rodapé.
- Totais mostram "…" enquanto a resposta não chega, em vez de 0.
- Legenda em pílulas clicáveis no lugar dos checkboxes, com os mesmos 7
  filtros. `AtendimentoLegendBar` perde `widthFactor`, `itemHeight`,
  `minColumnWidth` e `spacing`.
- Nova janela de detalhes do pino (`AtendimentoInfoCard`).
- Pílulas do mapa: "Fechar Street View" e dica quando não há pino escolhido.
- Voltar da grade ou fechar o Street View enquadra os pinos, em vez de abrir
  na visão do Brasil.
- Cores lidas do `ColorScheme` do app (`AtendimentoWebColors`): acompanha a
  skin e o modo claro/escuro.
- Grade do pacote com o estilo das grades do BackOffice.

## 0.1.39 — 2026-12-29

- `roteiro` atualizado para 0.2.4. A 0.1.38 apontava para um commit do roteiro
  que não está no GitHub, e o `pub get` falhava em máquinas sem ele em cache.
