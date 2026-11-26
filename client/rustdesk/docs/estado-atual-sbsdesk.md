# Estado atual do SBS Desk

Este documento registra o que o cliente Windows faz hoje e quais dependências
continuam fora deste repositório. O SBS Desk usa a interface Flutter e preserva
o motor de acesso remoto Rust derivado do RustDesk OSS.

## Comportamento implementado

- As faixas de título compacta, expandida e de Configurações iniciam o arraste
  nativo quando o gesto de arrastar é reconhecido, em vez de começar no clique.
  O gesto aceita mouse e toque; clique secundário não move a janela. Dois cliques
  na faixa alternam maximizar/restaurar. Botões e campos permanecem fora das
  áreas arrastáveis.

- A janela principal tem modo compacto e expandido. O cabeçalho de cada modo e
  o cabeçalho da sessão remota são áreas de arraste; o ícone de movimento e a
  dica “Arraste para mover a janela” identificam essas áreas. Campos, listas e
  conteúdo das configurações não iniciam o movimento da janela. No cabeçalho
  compacto, a pega “Mover” e a marca SBS iniciam movimento pelo gesto normal de
  arraste; duplo clique na marca alterna maximizar/restaurar.
- A navegação SBS Desk organiza Visão geral, Nova conexão, Meu computador,
  Dispositivos, Atividade, Segurança e Configurações. Páginas de configurações
  reutilizam os componentes Flutter existentes e ajustam seu conteúdo à largura
  disponível. Segurança abre diretamente sua página, sem repetir a navegação de
  categorias; a navegação completa permanece em Configurações. A
  navegação lateral vira uma faixa de ícones com dicas quando a
  janela tem menos de 920 pixels de largura.
- A página de atalhos de teclado aberta por Configurações usa tema escuro e
  cabeçalho SBS próprio. O título permite mover a janela; voltar e restaurar
  padrões são ações separadas, e a restauração vira botão de ícone em janelas
  com menos de 620 pixels.
- A página Meu computador expandida usa cards SBS para nome local do dispositivo,
  status real do serviço, ID e modo de autenticação. A senha temporária começa
  oculta e pode ser revelada, copiada ou renovada; senha permanente não é
  exibida. O botão de segurança abre a seção de permissões existente.
- Os modos compacto e expandido ajustam tamanho e posição à área útil do monitor
  atual, considerando a escala reportada pelo Windows. O tamanho salvo também é
  ajustado na inicialização, preservando janelas maximizadas e em tela cheia.
- As páginas Nova conexão, Segurança e Rede ajustam os formulários e diálogos
  SBS Desk à largura disponível, sem impor o mínimo de 500 pixels usado pelos
  diálogos de senha e proxy nas versões não SBS. No diálogo SBS de proxy, os
  rótulos passam para dentro dos campos abaixo de 550 pixels, liberando a
  largura para os controles. Na Segurança, a opção de dispositivos confiáveis e
  o botão de gerenciamento ficam empilhados quando a largura do painel é menor
  que 520 pixels; acima disso, permanecem na mesma linha.
- ID local, estado do servidor e contador de conexões vêm do motor do cliente.
  Dispositivos recentes e favoritos vêm dos modelos locais do RustDesk. A
  interface não inventa contagens de dispositivos ou conexões.
- No cliente SBS, o status do servidor de ID e o contador de conexões são
  atualizados pela resposta periódica do motor (`mainGetConnectStatus`). Esse
  estado confirma a conexão de rendezvous; não é uma verificação independente
  de saúde do relay `hbbr`.
- Atividade mantém um histórico local de sessões de controle remoto que
  receberam o primeiro quadro de vídeo. O registro é encerrado ao fechar a
  sessão, deduplicado quando a janela da mesma sessão é movida e limitado às
  200 sessões concluídas mais recentes. Ele guarda ID/nome do dispositivo e
  horários; não guarda senha. A tela permite apagar as sessões concluídas com
  confirmação e preserva entradas de sessões ainda abertas.
- Atividade consulta as janelas remotas abertas pelo gerenciador local de
  múltiplas janelas e mostra cada ID de sessão separadamente. A ação “Abrir”
  ativa a aba exata que respondeu à consulta.

## Limites atuais

- A barra da sessão remota mantém os comandos do motor e os organiza em grupos
  visuais para controles de tela/entrada, comunicação e encerramento. Os
  divisores são exclusivos do SBS Desk; as ações continuam ligadas aos mesmos
  comandos existentes do RustDesk OSS.

- O histórico é local ao perfil do usuário, não é criptografado pelo SBS Desk,
  não é sincronizado entre computadores e não é um registro de auditoria do
  servidor. Entradas incompletas, como tentativas sem primeiro quadro, não são
  mostradas como sessões concluídas.
- Não há neste checkout uma API empresarial SBS Desk para empresas, técnicos,
  MFA, RBAC, aprovação centralizada de dispositivos, tickets próprios ou
  auditoria central. A tela de Segurança controla opções do cliente RustDesk;
  ela não substitui essas funções de plataforma.
- O pedido de acesso transporta `my_id`, `my_name`, opções de sessão e um motivo
  opcional informado pelo solicitante. O motivo aparece na janela de aprovação
  nas versões novas; clientes antigos não o mostram. O protocolo não transporta
  organização ou identidade do solicitante verificada pela plataforma. Nome,
  ID e motivo são dados autodeclarados e não devem ser usados como prova de
  identidade.
- Não há neste checkout uma implantação `hbbs`/`hbbr` SBS Desk nem Compose de
  produção. Portanto, identidade e autorização centralizadas, bloqueio remoto,
  retenção central de 12 meses, chat auditável e roteamento obrigatório por
  relay ainda dependem de desenvolvimento e infraestrutura próprios.

## Dependências externas para conectar dois computadores

1. Um servidor RustDesk OSS compatível (`hbbs` e `hbbr`) precisa estar instalado
   e acessível pela rede dos dois computadores.
2. O endereço do servidor e a chave pública correspondente precisam estar
   configurados nas opções de rede do cliente. A chave não deve ser removida
   para contornar erros de conexão.
3. DNS/IP público, firewall, roteador/NAT e disponibilidade de banda precisam
   permitir a comunicação exigida pelo servidor. A conexão direta ou por relay
   depende das condições de rede de ambos os lados.
4. Este pacote não fornece domínio, VPS, certificados, backup, monitoramento ou
   administração do servidor. Esses itens precisam ser fornecidos e operados
   separadamente.

## Alteração recente

- A movimentação das áreas de título usa reconhecimento de gesto de arraste,
  funciona com mouse ou toque e alterna maximizar/restaurar com duplo clique.
  Validação dedicada: `puro --env nexus flutter test
  test/sbs_window_drag_area_test.dart` passou (4 testes), cobrindo arraste com
  mouse, toque, clique secundário e duplo clique. A suíte Flutter completa
  passou (198 testes, 2 ignorados), e `puro --env nexus flutter build windows
  --release` gerou o build atualizado. O pacote portátil e o instalador foram
  recriados a partir desse build.
- Na tela Segurança, a opção de dispositivos confiáveis se adapta à largura
  disponível para evitar que o botão de gerenciamento corte o texto do controle.
  Validação dedicada: `puro --env nexus flutter test
  test/sbs_responsive_setting_actions_test.dart` passou (2 testes), cobrindo
  painel estreito (360 px) e largo (700 px).
- A página interna de atalhos de teclado agora usa cores SBS, permite mover a
  janela pelo cabeçalho e adapta a ação Restaurar padrões em larguras menores.
  Testes do cabeçalho passaram (2 testes); o editor e o fluxo de confirmação
  continuam ligados ao modelo e às funções compartilhadas existentes.
- Meu computador expandido agora mostra status e ID do modelo real e mascara a
  senha temporária por padrão. Testes dedicados passaram (2 testes), cobrindo
  largura estreita, exibição da senha e ações de renovar/configurar segurança.
- Nas abas de sessão remota SBS Desk, um selo DIRETA ou RELAY agora aparece ao
  lado do ID da conexão. O valor vem do estado de transporte informado pelo
  motor (`ConnectionTypeState`); o indicador é oculto nas variantes que não são
  SBS Desk. A barra da sessão também mostra esse estado; seu indicador e dica
  usam a segurança e o tipo de transporte atualizados pelo motor. A interface
  original do RustDesk mantém o toolbar e o ícone de estado na aba. O botão SBS
  de encerramento usa um ícone de chamada e o rótulo Desconectar, preservando
  o fluxo de auditoria antes de fechar a sessão.
- Validação desta alteração: `puro --env nexus flutter test` passou (184 testes,
  2 ignorados); `puro --env nexus flutter build windows --release` passou.
  O analisador reporta avisos preexistentes sobre `colorScheme.background`,
  `MaterialState` e estilo nesses arquivos, sem erros de build. O executável
  portátil tem o mesmo SHA-256 do build Flutter.
- No convite remoto SBS Desk, os controles reais de permissão agora mostram
  rótulos localizados abaixo dos ícones. A grade SBS usa três colunas e mais
  altura para manter os nomes legíveis; o cliente não personalizado preserva
  a grade original de quatro colunas e a altura existente. Enquanto o pedido
  está pendente, o cabeçalho informa que nome e ID vêm do solicitante e não
  estão verificados; o painel é identificado como permissões solicitadas.
- Validação do convite: a suíte `puro --env nexus flutter test` passou (186
  testes, 2 ignorados) e `puro --env nexus flutter build windows --release`
  gerou o executável Windows. O analisador reporta avisos informativos antigos
  de API depreciada e estilo em `server_page.dart`; nenhum erro de build.

## Compilação e distribuição

O pacote Windows é gerado por `scripts/build-sbsdesk-windows.ps1` e o instalador
por `scripts/build-sbsdesk-installer.ps1`. O processo local usado para esta
entrega requer Puro com o ambiente Flutter `nexus`, a toolchain Windows do
Flutter/Rust e Inno Setup 6 para compilar o instalador. A assinatura de código
Windows não está configurada; o instalador gerado não é assinado.

## Validação visual

O processo SBS Desk já aberto pode encaminhar uma nova execução para a instância
existente. A compilação e os testes Flutter validam o código, mas não substituem
a inspeção visual da nova interface em execução; para isso, encerre a instância
anterior quando não houver sessão remota ativa e inicie o pacote mais recente.


### Tela Nova conexão (atualização)

A página Nova conexão foi reorganizada para SBS Desk: rótulo claro do ID remoto, campo com foco visual, botão Conectar em largura total e opções avançadas no menu. O campo continua usando o controlador, o autocomplete de dispositivos, o envio por Enter e os callbacks `connect()` do cliente; não foi criada uma conexão simulada. A suíte Flutter completa passou após a alteração (198 testes, 2 ignorados). A análise isolada do arquivo não concluiu durante a execução; a compilação Windows está sendo usada como validação de compilação desta entrega.

### Responsividade das configurações (atualização)

Os cartões das seções SBS Desk agora respeitam a largura disponível na aba, com largura máxima de 600 px. Isso evita que a largura fixa do conteúdo exceda uma janela estreita. Foram adicionados testes de layout em painel de 360 px e painel de 850 px; ambos passaram sem overflow. A compilação Windows está em andamento para validar a integração com a tela completa.

Ajuste complementar de configuração: dentro do workspace SBS, removi o cabeçalho interno duplicado. O título e a área de arraste ficam no cabeçalho principal da janela. `DesktopSettingPage` conserva o cabeçalho próprio nos demais usos. Testes de responsividade (4) e build Windows passaram; o executável do pacote corresponde ao binário compilado (SHA-256 `AF73460A7BAC9BDBFDF35AF7173218420E6548AE1AD6DD9DDD90C703279D1795`). Pacote portátil, ZIP e instalador foram recriados.

### Barra da sessão remota (atualização)

A barra SBS agora identifica a sessão pelo ID remoto conectado, em formato compacto horizontal e em ícone com dica quando a barra está encaixada na vertical. Os comandos continuam nos widgets e callbacks originais do cliente. A suíte Flutter completa passou (202 testes, 2 ignorados), o build Windows passou, e o portátil foi verificado contra o binário compilado (SHA-256 `0001BA7C5BCDF9926BBEC17C1BC6D9670A31DB72DF03E5A56F01A92724198613`). Instalador e ZIP foram atualizados; o ZIP inclui executável e licença AGPL.

Observação de execução: ao iniciar o pacote atualizado, o mecanismo de instância única encaminhou a abertura para o processo SBS Desk já existente (`SBSDesk-1.5.3+71-win64`). Portanto, o processo visível segue com o binário antigo e a inspeção visual do novo ainda não foi possível. Não encerrei essa instância, pois pode haver uma sessão remota ativa. O novo binário permanece disponível na pasta `SBSDesk-1.5.3+71-settings-responsive-win64`.

### Identificação da sessão remota

A barra SBS exibe agora o ID remoto conectado. No encaixe horizontal mostra um bloco compacto com o ID; na orientação vertical mantém ícone e identificação acessível por tooltip. Testes específicos (2) e suíte Flutter completa (202 testes, 2 ignorados) passaram; build Windows e Inno Setup também. O executável portátil corresponde ao binário compilado (SHA-256 `C55E0336E79B73F75BF3432B45E6EBD53D6F91F5E81F7AB5A0CA37F543DCD089`). O ZIP foi conferido e contém `SBSDesk.exe` e a licença AGPL.

### Ação de encerramento da sessão

No encaixe horizontal da barra remota SBS, o botão de encerramento agora exibe o texto `Desconectar`; na barra vertical preserva o ícone para economizar largura. O clique continua passando por `showConnEndAuditDialogCloseCanceled` antes de fechar a sessão. Validação: suíte Flutter completa (202 testes, 2 ignorados), compilação Windows e Inno Setup passaram. O executável portátil corresponde ao build (SHA-256 `229AA9DB8A8672DC8E3186A116468A9567405EACC2F5D68B01FA806B5E15F321`) e o ZIP contém o executável e a licença AGPL.

### Dispositivos em lista e cartões

A tela Dispositivos agora oferece alternância entre lista e cartões em larguras a partir de 620 px; em janelas estreitas volta à lista sem perder a preferência. Os cartões exibem nome/alias, ID, plataforma e presença reportada pelo modelo, além de Conectar e ações de renomear/favoritar/remover. Estados sem presença ficam como “Sem presença”, sem afirmar offline. Os testes do cartão passaram (2); a suíte Flutter completa passou (204 testes, 2 ignorados). Build Windows e Inno Setup passaram, e o ZIP inclui executável e licença AGPL. SHA-256 do binário e pacote: `71CD973301DB1DD62001C36C46FB5CB2F04DEC7E31A2EE0F7A49209C7F2F5B3B`.

### Transferência de arquivos responsiva

A janela de transferência agora adapta as três áreas (este computador, computador remoto e fila) à largura disponível. Em espaço amplo mantém as colunas simultâneas; em janela estreita oferece seletor de painel e mantém os widgets montados para preservar o estado. O layout local opcional continua respeitando a variante web existente. Testes focados (3) e suíte Flutter completa (207 testes, 2 ignorados) passaram. `git diff --check`, compilação Windows Release e Inno Setup também passaram. O ZIP contém `SBSDesk.exe` e `LICENSE-AGPL-3.0.txt`; o executável portátil foi comparado ao binário compilado.

Pacote: `SBSDesk-1.5.3+71-file-transfer-responsive-win64`; instalador: `SBSDesk-Setup-1.5.3+71-file-transfer-responsive-x64.exe`. SHA-256 do executável: `BDD08DAB00D347C8F1856969ED3AC24ECCA0C2B74E67D26B5083897F82AECD5C`.

A inspeção visual segue pendente: há uma instância antiga já aberta, possivelmente com sessão remota. Ela não foi encerrada automaticamente.


### Arraste mais responsivo da janela SBS

A área personalizada de título agora inicia o movimento após 3 px de deslocamento intencional do ponteiro, sem aguardar o limiar de pan padrão do Flutter. Cliques secundários continuam sem mover a janela, toque continua suportado e duplo clique ainda maximiza/restaura. O teste novo de movimento curto passou junto com os outros testes de arraste (5); a suíte Flutter completa passou (208 testes, 2 ignorados). Build Windows Release, Inno Setup, integridade do ZIP (executável e licença), comparação do executável empacotado com o build e `git diff --check` passaram. SHA-256: `E84626C91EE275E9D648B3FBBFBA25A5831348979FDA77EF5A27897F9A134857`.

Pacote: `SBSDesk-1.5.3+71-window-move-responsive-win64`; instalador: `SBSDesk-Setup-1.5.3+71-window-move-responsive-x64.exe`. A inspeção visual ainda não foi feita porque a instância antiga pode estar em uma sessão remota; ela não foi fechada.

### Alvo de arraste ampliado no cabeçalho compacto

No modo compacto, o controle `Mover` agora mantém a mesma aparência, mas sua área de interação ocupa 72 × 52 px, incluindo o espaço vertical do cabeçalho. Os botões Expandir e Configurações continuam fora da área arrastável. Os testes focados de layout da janela e movimentação passaram (7); o build Windows Release e o instalador passaram, o ZIP contém o executável e a licença, e o executável portátil corresponde ao binário compilado. `git diff --check` passou. SHA-256: `56D38BA92E0AAC1FA999182299EB7121BEAFB5F366FFF680698A0B152038AC8A`.

Pacote: `SBSDesk-1.5.3+71-window-move-easy-win64`; instalador: `SBSDesk-Setup-1.5.3+71-window-move-easy-x64.exe`.

### Modo somente visual no pedido de acesso

No painel SBS de conexão recebida, adicionei a ação `Somente visualizar`. Ela desativa as permissões opcionais que estiverem habilitadas antes da decisão: controle de teclado/mouse, área de transferência, áudio, arquivos, reinício, gravação e, conforme plataforma/suporte, bloqueio de entrada e modo privacidade. Sessões de câmera só alteram áudio e gravação. A ação continua sujeita à política existente de alteração de permissões e não aceita a sessão; o botão `Accept` permanece uma decisão separada do usuário. Foram adicionados três testes para política desktop, exclusão de permissões não suportadas e sessão de câmera. Suíte Flutter completa: 211 testes passaram e 2 foram ignorados. Build Windows Release, Inno Setup, conteúdo obrigatório do ZIP, comparação do executável e `git diff --check` passaram. SHA-256: `46818D6C160FC9CCA1A0541DC76AE5B11D55B63EB825CA0DD867A54D1F51C1D1`.

Pacote: `SBSDesk-1.5.3+71-view-only-approval-win64`; instalador: `SBSDesk-Setup-1.5.3+71-view-only-approval-x64.exe`.

### Versão real na tela Sobre

A tela Sobre não exibe mais a versão fixa `V0.1`; agora mostra o número retornado pelo build (`1.5.3+71`), igual à versão compilada do cliente. A atribuição ao RustDesk OSS e o texto de licença permanecem separados. Os testes de responsividade/configurações passaram (6), o build Windows Release passou, e o portátil/instalador foram reconstruídos. O ZIP contém executável e licença AGPL; o hash SHA-256 do portátil foi conferido contra o executável compilado.

Pacote: `SBSDesk-1.5.3+71-version-screen-win64`; instalador: `SBSDesk-Setup-1.5.3+71-version-screen-x64.exe`.


### Limpeza de disco (16/11/2026)

`cargo clean` removeu o diretório regenerável `client/rustdesk/target`: 17.667 arquivos e 11,4 GiB. O espaço livre da unidade C: passou de aproximadamente 17,1 GiB para 26,5 GiB ao concluir a limpeza; esse valor pode variar com outras atividades do sistema. O portátil atual, o instalador mais recente, os fontes e as dependências vcpkg foram mantidos. Os builds Flutter (`.dart_tool`, `build`, Windows ephemeral) e cópias antigas em `client/dist` continuam ocupando espaço; a limpeza do Flutter não rodou porque o ambiente Puro não encontrou Git, e a remoção das cópias em `dist` foi recusada pelo bloqueio automático de política. O próximo build Rust recompilará os artefatos removidos.

