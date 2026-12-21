# Novidades do FotoPrint

## [2.1.1] - 2026-12-21

- **Trocar licença no FotoPrint sem remover a actual**: na janela **Definições → Licença**, uma licença activa passa a mostrar o botão **Trocar licença…**. Abre o campo para colar o novo código (por exemplo, uma licença reemitida com o titular, Mac ou validade alterados) e **Ativar nova licença**; se o código for inválido, a licença actual mantém-se activa. Inclui botão **Cancelar**.
- Na app **FotoPrint Licenças** (1.3, build 4), a ação de edição fica mais visível: botão **Editar** em cada linha e **Editar licença…** no painel do código, além do lápis; permite alterar titular, número de série do Mac e validade e reemitir o código com o mesmo número de licença.
- 419 testes automáticos mantidos.

## [2.1.0] - 2026-12-21

- **Cancelamento de licenças com revogações assinadas:** o FotoPrint consulta a lista assinada `licencas-revogadas.txt` no GitHub (Ed25519 com a chave pública da app), guarda uma cópia local em `~/Library/Application Support/FotoPrint/revogadas.txt` e recusa licenças canceladas ("Esta licença foi cancelada."), passando ao modo limitado e bloqueando as actualizações dessa licença. Offline usa a última lista descarregada; a ativação de um código cancelado é rejeitada.
- **Nova app «FotoPrint Licenças»** (`dist/FotoPrint Licenças.app`, código em `LicenseManagerApp/`, build com `Scripts/build_license_app.sh`): gera códigos Ed25519 para um número de série de Mac com validade permanente ou em dias, mostra a lista de licenças geradas (número, titular, Mac, data, validade, estado), permite copiar o código, **cancelar** (com confirmação) e **reativar**, e publica a lista assinada de revogações no GitHub via `gh` (botão **Publicar revogações**; se não houver `gh`, exporta para `~/Library/Application Support/FotoPrintLicencas/revogadas.txt`).
- Registo das licenças geradas em `~/Library/Application Support/FotoPrintLicencas/registro.json`; inclui as licenças já emitidas (CP-2026-0001, 0003, 0004 e a nova CP-2026-0005 para `GK9DC2QM4H`).
- **419 testes automáticos** (7 novos para a lista assinada de revogações: formato, assinatura, chave errada, token malformado, comparação de números e lista vazia).

## [2.0.2] - 2026-12-18

- **Folha das miniaturas sem cabeçalho**: removido o cabeçalho `FOLHA DEMO · <evento>` / `Folha X de N` e a linha divisória; as 9 miniaturas (3×3) passam a aproveitar a página inteira, começando a 20 pt da margem superior, com miniaturas maiores.
- Mantida a página horizontal 15×20 cm (8×6″), as etiquetas azuis com o número da foto e a paginação de 9 em 9.
- **412 testes automáticos** (1 novo: a grelha começa na margem superior, sem espaço de cabeçalho).

## [2.0.1] - 2026-12-18

- **Renomeação automática da pasta da app em instalações antigas**: quando o Sparkle actualiza uma instalação que estava em `/Applications/CitizenPrint.app`, mantinha o nome antigo do ficheiro no Finder. Agora, ao arrancar, a FotoPrint detecta a pasta `CitizenPrint.app` em `/Applications` (ou `~/Applications`), renomeia-a para **`FotoPrint.app`**, relança a nova instância e termina a antiga; as actualizações seguintes já ficam em `FotoPrint.app`.
- Corrigido o nome na barra de menus, janela, Definições e créditos em instalações actualizadas (o pacote passa a conter `FotoPrint.app` e executável `FotoPrint`).

## [2.0.0] - 2026-12-18

- **A app passa a chamar-se FotoPrint** (anteriormente CitizenPrint): novo nome no menu, janela, Definições, painel «Acerca de», créditos, nomes dos ficheiros PDF exportados (`FotoPrint-10x15-…pdf` / `FotoPrint-15x20-…pdf`), títulos das janelas de impressão/PDF e pacote de actualização (`FotoPrint-<versão>.zip` com `FotoPrint.app`).
- **Novo ícone igual ao do website fotoestudio.mamfo.net**: câmara dourada `#E7B86A` (anel da objetiva, centro, corpo superior e flash) sobre quadrado escuro `#1C1917` com cantos arredondados, no estilo de ícone macOS com sombra suave — gerado por `Scripts/make_icon.swift` e incluído em `AppIcon.icns`.
- **Continuidade das actualizações e dados**: o identificador interno `pt.citizenprint.app`, as chaves de preferências e o feed Sparkle do repositório `mamfo/CitizenPrint` foram mantidos para que instalações antigas recebam a v2.0.0; na primeira execução, a pasta de dados `~/Library/Application Support/CitizenPrint` (licença, eventos) é migrada automaticamente para `~/Library/Application Support/FotoPrint`. Se a pasta nova já existir, os ficheiros em falta são trazidos e a antiga é limpa.
- **411 testes automáticos** (7 novos para a migração de dados: mover a pasta antiga, preservar uma licença já existente na pasta nova, juntar ficheiros em falta e não criar nada quando não há pasta antiga).

## [1.14.0] - 2026-12-18

- **Folha demo na horizontal com 9 miniaturas por folha**: a página demo passa a ser **20×15 cm** (página 8×6″ horizontal, papel `(6x8)` da CY-02 com orientação horizontal) e leva **9 miniaturas numeradas por folha em grelha 3×3**, em vez de 8 por folha em 2×4.
- Cada miniatura continua ajustada sem cortes, com etiqueta azul e número branco por baixo; cabeçalho com `FOLHA DEMO · <evento>` e `Folha X de N`; atualizados o botão (*Folha demo 15×20 · 9 miniaturas*), os lembretes do painel de impressão e a paginação (ex.: 10 fotos → 2 folhas: 9 + 1).
- **404 testes automáticos** (3 novos/atualizados: grelha 3×3, página horizontal 8×6″ a 600/300 dpi, 9 miniaturas e 9 etiquetas por folha e paginação de 9 em 9).

## [1.13.0] - 2026-12-18

- **Impressão simulada (teste)** no modo Evento: botão **Simular impressão** na barra lateral (e *Ficheiro → Simular Impressão (teste)…*) que regista as fotografias escolhidas no evento e no histórico **sem abrir o diálogo de impressão nem enviar nada para a impressora**.
- Pede confirmação, conta para o total do evento (incluindo cópias repetidas) e aparece no histórico com a etiqueta laranja `simulada`; pode ser apagada com o lixo ou *Eliminar registos*.
- A exportação JSON identifica as entradas simuladas com `"simulada": true`; os totais CSV continuam a incluir todas as fotografias (reais e simuladas). Ficheiros `eventos.json` antigos sem o campo `simulated` continuam compatíveis.
- **401 testes automáticos** (8 novos para impressões simuladas: marcação, totais, exportação JSON/CSV e compatibilidade com arquivos antigos).

## [1.12.0] - 2026-12-18

- **Cópias repetidas na lista de números**: o cliente pode pedir 2 ou mais cópias da mesma fotografia; escrever o mesmo número várias vezes (ex.: `101`, `101`, `102`) passa a ser aceite e cada linha conta como uma fotografia/cópia adicional, pela ordem escrita.
- A grelha mostra uma entrada por cópia, a contagem `N de M seleccionadas`, o histórico (`Fotos | Hora | Total`), o total do evento e a exportação CSV/JSON preservam as repetições (ex.: `101,101,102` com total 3). A lista de «Não encontradas» continua a mostrar cada número em falta apenas uma vez.
- A dica do editor passou a indicar «Um número por linha · repita para cópias».
- **393 testes automáticos** (8 novos/atualizados para cópias repetidas no parsing, totais do evento, histórico e exportação CSV/JSON).

## [1.11.0] - 2026-12-18

- **Folha demo 15×20 cm com 8 miniaturas numeradas por folha**: botão **Folha demo 15×20 · 8 miniaturas** no modo Evento que imprime todas as fotografias numeradas da pasta em folhas 15×20 cm (papel `(6x8)` da CY-02, sem margens), em grelha 2 colunas × 4 linhas.
- Cada miniatura é ajustada sem cortar a foto e tem por baixo o **número da fotografia** numa etiqueta azul com números brancos; cabeçalho com `FOLHA DEMO · <evento>` e `Folha X de N`; fundo branco e imagens com contorno/sombra suaves.
- A folha demo usa o pipeline de impressão da CY-02 com lembrete próprio no painel de impressão (`(6x8)`, 8 miniaturas por folha) e **não conta** como fotografias impressas no evento nem entra no histórico.
- **385 testes automáticos** (22 novos para a folha demo: 8 por folha, paginação 8+1, dimensões 6×8″ a 600/300 dpi, 8 miniaturas desenhadas nas 8 células, etiquetas com número, células vazias em branco e proporções das miniaturas).

## [1.10.0] - 2026-12-18

- **Renomear fotos para números** no modo Evento: botão **Renomear fotos…** na secção *Pasta das fotografias* que renomeia os ficheiros de imagem originais da pasta, por ordem natural do nome, para números sequenciais sem zeros à esquerda (`1.jpg`, `2.jpg`, …), mantendo a extensão e com número inicial configurável (por exemplo `1` ou `101`).
- Renomeação em duas fases (sem sobrescrever): valida pastas diferentes, conflitos com ficheiros/pastas existentes e ficheiros não suportados/subpastas (que ficam intactos), pede confirmação e limpa os números escritos após renomear para evitar seleccionar os ficheiros errados.
- O restante fluxo PhotoPrint fica confirmado no modo Evento: escolher pasta, escrever os números das fotografias escolhidas por cliente, imprimir com confirmação, guardar o registo dos números/hora/total no histórico e no total do evento, duplo clique para repetir e exportação de totais no fim.
- **363 testes automáticos** (22 novos para a renomeação: ordem natural, extensões, números iniciais sem zeros à esquerda, colisões/troca de nomes sem perda, conflitos, pastas diferentes e ficheiros ignorados).

## [1.9.0] - 2026-12-18

- **Novo ícone da app**, mais adequado ao programa: uma folha 15×20 cm com **duas fotografias 10×15 cm lado a lado** (cena de fim de tarde e cena costeira), a **linha tracejada laranja de corte** entre as duas e a frente escura de uma **impressora fotográfica** com a ranhura de saída do papel, o «M» mamfo.net e uma luz de estado laranja, sobre o gradiente azul → laranja da marca.
- `Scripts/make_icon.swift` redesenhado em Core Graphics: gera diretamente `AppIcon.icns` (todas as variantes do iconset via `iconutil`) ou um PNG 1024×1024, sem recursos externos.

## [1.8.0] - 2026-12-18

- **Modo Evento (fotografias por número)** na barra lateral, alternável com o modo Fotografias:
  - no início marca-se o **evento** (nome + *Iniciar evento*); todas as fotografias impressas ficam registadas no total desse evento;
  - escolhe-se a **pasta das fotografias numeradas** e escrevem-se os **números** (um por linha). A procura é exacta na raiz da pasta, **sem zeros à esquerda nem prefixos** (`101.jpg`/`101.JPG`/`101.jpeg` sim; `0101.jpg` e `IMG_0101.jpg` não), nas extensões de imagem suportadas;
  - grelha central com as fotografias encontradas e as que faltam assinaladas a vermelho, contagem `N de M fotografia(s) seleccionadas` e lista de números em falta;
  - painel **Fotos Impressas** com histórico do evento (`Fotos | Hora | Total`), total impresso, apagar registo individual, *Eliminar registos* com confirmação e duplo clique para repor os números no editor;
  - a impressão usa o pipeline da CY-02 (2 fotos 10×15 cm por folha ou 15×20 cm), só regista no evento depois de a impressão ser confirmada e limpa os números após sucesso;
  - no fim, **Terminar evento…** guarda os totais num ficheiro escolhido pelo utilizador em **CSV** (`evento_id,evento,inicio,fim,total_fotos,total_impressoes`) ou **JSON** (`schema: citizenprint.evento.v1`, totais e detalhe das sessões de impressão, pronto para futura integração CRM) e arquiva o evento em `~/Library/Application Support/CitizenPrint/eventos.json`.
- **Licenciamento e modo limitado**:
  - a app instala-se e funciona **sem licença em modo limitado**: até 2 fotografias por trabalho; o modo Evento, a exportação PDF e as actualizações automáticas ficam bloqueados;
  - licenças **Ed25519** assinadas, com titular, número de série de licença, validade opcional e **bloqueio ao número de série do Mac**; ativação/remoção em **Definições** (`⌘,`), que mostra o número de série do Mac e o estado da licença;
  - **actualizações só com licença activa**: o Sparkle não arranca sem licença, o feed é recusado pelo delegate e o item *Verificar Actualizações…* fica desactivado;
  - utilitário local `Scripts/license.sh` (`keygen`, `issue` com `--this-mac`/`--mac`/`--days`, `inspect`); chave privada fora do repositório em `~/.config/citizenprint/license_ed25519_key`, chave pública em `LicenseCore.swift`.
- **341 testes automáticos** (102 novos): parsing e resolução de números/ficheiros sem zeros à esquerda, subpastas ignoradas, prioridade de extensões, arquivo e totais de eventos, exportação CSV/JSON, validação Ed25519 (assinaturas, versão, expiração, bloqueio ao Mac) e política do modo limitado.

## [1.7.0] - 2026-12-16

- **Impressão 2-up no driver Citizen CY-02 (como no vídeo / LinkServer)**: nos modos de duas fotos, a app passa a usar os **formatos múltiplos do driver macOS da CY-02** — **PR (4x6)x2** nas fotos verticais e **(6x4)x2** nas fotos horizontais (papéis PPD `102x153mmx2` e `153x102mmx2`). Envia as fotografias em pares de páginas 10×15 cm e a CY-02 **imprime as duas na mesma folha 15×20 cm e corta a folha em duas fotografias individuais de 10×15 cm** (corte automático por fotografia, sem cortes manuais).
- No modo 15×20, a app seleciona o papel **(6x8)** (PPD `153x204mm`): uma fotografia 15×20 cm (ou 20×15 cm) por folha, cortada pela impressora no fim.
- A **Citizen CY-02 é pré-selecionada automaticamente** quando o driver está instalado; noutras impressoras a app mantém o fallback para páginas 4×6″/6×8″ comuns.
- As fotos continuam a ser ajustadas para preencher por completo a área 10×15 cm **sem margens** (recorte central quando a proporção é diferente); em trabalhos mistos, as páginas da orientação minoritária são rodadas na página.
- A última foto ímpar é sempre repetida para completar o par (removida a opção de duplicação, porque o formato múltiplo da CY-02 trabalha aos pares); os lembretes do painel de impressão indicam o papel exato do driver (`PR (4x6)x2`, `(6x4)x2` ou `(6x8)`) e explicam o corte automático.
- Interface e ajuda actualizadas (sem interruptores de opções; texto sobre o corte por fotografia e o formato múltiplo); **239 testes automáticos** (19 novos para a deteção da CY-02, formatos múltiplos, nomes PPD e mapeamento de orientação).

## [1.6.0] - 2026-12-16

- **Impressão sempre sem margens (borderless)**: as fotografias enchem agora a página de bordo a bordo em todos os formatos. Foi removida a opção «Caber inteira», que deixava margens brancas; quando a proporção da foto difere da do papel (2:3 nas fotos 10×15 cm; 3:4 nas fotos 15×20 cm), o excesso é recortado simetricamente ao centro.
- Impressão com paginação *clip* a 100 % (sem escala): mesmo que o driver reporte uma área imprimível menor, a fotografia nunca é encolhida com bordas brancas.
- Interface, ajuda e exportação PDF simplificadas (sem a opção de ajuste «caber»); **220 testes automáticos**.

## [1.5.1] - 2026-12-16

- **Menu lateral corrigido**: o conteúdo da barra lateral (logótipo, lista de fotos, opções, resumo e botões) fica agora centrado com margens iguais de 16 px à esquerda e à direita.
- O seletor de disposição (Lado a lado / Empilhadas / 15×20 / Automático) foi compactado para caber na largura da barra; era o seu tamanho mínimo que empurrava todo o conteúdo 16 px para a esquerda, deixando-o encostado e cortado no bordo da janela.
- A barra lateral passa a recortar o conteúdo nos seus limites, pelo que nenhum controlo futuro poderá voltar a deslocar ou cortar o menu.

## [1.5.0] - 2026-12-16

- A janela da app abre sempre **centrada no ecrã principal** (o do menu bar), mesmo que a última posição guardada estivesse noutro monitor ou parcialmente fora do ecrã — o menu lateral aparece sempre por inteiro.
- Se a janela guardada for maior do que o ecrã, é redimensionada com uma pequena margem e centrada.

## [1.4.0] - 2026-12-16

- **Corte automático pela impressora**: nos modos Lado a lado, Empilhadas e Automático, cada fotografia 10×15 cm segue agora como uma **página individual 4×6″/6×4″**, pelo que a Citizen CY-02 imprime e corta cada foto sozinha — duas fotos individuais por cada 15×20 cm de rolo, sem cortes manuais.
- O diálogo de impressão fica pré-configurado com o papel **4×6″ (10×15 cm)** nesses modos e **6×8″ (15×20 cm)** no modo 15×20, com lembretes actualizados.
- A exportação PDF gera uma página por fotografia impressa (4×6″/6×4″ ou 6×8″/8×6″).
- Removidas as opções de marcas de corte impressas e de guia de corte; a pré-visualização mostra apenas uma divisória tracejada no ecrã entre as duas fotos de cada par.
- Resumo lateral, ajuda e textos actualizados; **222 testes automáticos** (67 novos para as páginas individuais e o corte pela impressora).

## [1.3.0] - 2026-12-16

- **Marca mamfo.net Software em toda a app**: novo ícone com o símbolo da marca (gradiente azul → laranja e «M» branco), logótipo «mamfo.net SOFTWARE» na barra lateral e na janela de Definições, rodapé «© 2026 mamfo.net Software» no painel «Acerca de» e nas Definições.
- Botões principais com o gradiente azul da marca; ligações para [mamfo.net](https://mamfo.net) na Ajuda, nas Definições e no menu Ajuda; crédito de marca no ecrã inicial e na Ajuda.
- `NSHumanReadableCopyright` actualizado para «© 2026 mamfo.net Software · CitizenPrint».

## [1.2.0] - 2026-12-16

- Nova disposição **15×20**: uma fotografia por folha, impressa em 15×20 cm inteira — na vertical (15×20 cm) para fotos verticais e na horizontal (20×15 cm) para fotos horizontais, sem linha de corte.
- A pré-visualização, a impressão e a exportação PDF tratam cada folha 15×20 como uma página 6×8″ ou 8×6″, incluindo trabalhos que misturam fotos verticais e horizontais.
- Seletor de disposição com quatro opções (Lado a lado, Empilhadas, 15×20 e Automático); no modo 15×20, as opções de duplicação e de marcas/guia de corte ficam desactivadas.
- Resumo lateral e ajuda actualizados para explicar a proporção 3:4 do papel 15×20 cm (com «Preencher» a foto é recortada ~11 % no lado maior; com «Caber inteira» ficam margens brancas).
- 155 testes automáticos (45 novos para a folha inteira 15×20: disposição, orientação, recorte, margens, páginas físicas e PDF).

## [1.1.1] - 2026-12-16

- Janela **Definições**: os interruptores de actualizações automáticas sincronizam-se agora com o estado real do Sparkle e mostram a data da última verificação de actualizações.
- Pequenas melhorias de texto e de estabilidade.

## [1.1.0] - 2026-12-16

- **Actualizações automáticas** com Sparkle 2.11: a app verifica diariamente as releases do GitHub, descarrega e instala novas versões em segundo plano (assinatura EdDSA verificada antes de instalar).
- Nova janela **Definições** (`⌘,`) para ligar/desligar a verificação e a instalação automática de actualizações.
- Item **Verificar Actualizações…** no menu da aplicação e ligações ao projecto e às novidades no menu **Ajuda**.
- Publicação automática das releases (app universal, notas de versão e `appcast.xml`) através do GitHub Actions.
- Restantes funcionalidades da versão inicial: duas fotos 10×15 cm por folha 15×20 cm (lado a lado, empilhadas ou automático), pré-visualização, guia e marcas de corte, exportação PDF e impressão sem margens a 600 dpi.

## [1.0.0] - 2026-12-16

- Versão inicial: composição de duas fotografias 10×15 cm numa folha 15×20 cm (6×8″) para a Citizen CY-02, pré-visualização das folhas, marcas de corte opcionais, exportação PDF e impressão pelo diálogo nativo do macOS.
