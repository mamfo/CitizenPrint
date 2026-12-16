# Novidades do CitizenPrint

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
