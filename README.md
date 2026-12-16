# CitizenPrint

**Um produto [mamfo.net](https://mamfo.net) Software** — a identidade visual da app usa a marca mamfo.net (símbolo em gradiente azul → laranja com o «M» branco) no ícone, na barra lateral, nas Definições, no painel «Acerca de» e na Ajuda.

App nativa para macOS para a impressora fotográfica **Citizen Systems CY-02** que faz o mesmo que o fluxo de impressão **PR (4x6) x 2 / (6x4) x 2** do driver/LinkServer da Citizen: ajusta as fotografias ao formato **10×15 cm (sem margens)** e envia-as em pares, para que a CY-02 **imprima duas fotos 10×15 cm em cada folha 15×20 cm e corte a folha em duas fotografias individuais** (corte automático por fotografia). Também imprime **uma fotografia 15×20 cm inteira por folha** (modo **15×20**, papel `(6x8)`).

Com duas fotos por cada folha 15×20 cm obtém **duas fotografias 10×15 cm** em vez de uma, poupando até **metade do papel e da fita de sublimação**: com 8 fotos gasta 4 folhas 15×20 cm em vez de 8.

- Repositório: <https://github.com/mamfo/CitizenPrint>
- Releases e versões: <https://github.com/mamfo/CitizenPrint/releases>
- Feed de actualizações: <https://github.com/mamfo/CitizenPrint/releases/latest/download/appcast.xml>

---

## Como é que a impressão funciona (2 fotos 10×15 por folha 15×20, com corte pela impressora)

O driver macOS da Citizen para a CY-02 (`CY.ppd`, versão 1.0.2) tem **papéis de disposição múltipla** — os mesmos que o LinkServer usa no Windows com os nomes `PR (4x6) x 2`, `(6x4) x 2` e `(6x8)`. A app usa esses formatos directamente:

| Modo da app | Formato no driver (PPD) | Página enviada | O que a CY-02 faz |
| --- | --- | --- | --- |
| **Lado a lado** (fotos verticais 10×15 cm) | **PR (4x6)x2** (`102x153mmx2`) | 1 página retrato 4×6″ (297,6 × 442,56 pt) por foto | Agrupa 2 páginas por cada folha 15×20 cm, imprime as duas fotos 10×15 cm e **corta a folha em duas fotografias** |
| **Empilhadas** (fotos horizontais 15×10 cm) | **(6x4)x2** (`153x102mmx2`) | 1 página paisagem 6×4″ (442,56 × 297,6 pt) por foto | Agrupa 2 páginas por cada folha 15×20 cm, imprime as duas fotos 15×10 cm e **corta a folha em duas fotografias** |
| **Automático** | `PR (4x6)x2` ou `(6x4)x2` conforme a maioria das páginas do trabalho | 2 páginas por folha 15×20 cm | Igual aos anteriores (pares de fotos, corte automático) |
| **15×20** (foto inteira) | **(6x8)** (`153x204mm`) | 1 página 6×8″ (442,56 × 584,64 pt) retrato, ou 584,64 × 442,56 pt em paisagem | Imprime uma fotografia 15×20 cm (ou 20×15 cm) por folha e corta-a no fim |

- **Ajuste das fotos:** cada fotografia é sempre ajustada para **preencher por completo a sua área 10×15 cm, sem margens** (ou a folha 15×20 cm no modo 15×20). Se a proporção da foto diferir da do formato (2:3 nas fotos 10×15 cm; 3:4 nas fotos 15×20 cm), o excesso é recortado simetricamente ao centro — como numa impressão fotográfica sem margens.
- **Corte por fotografia:** é a própria CY-02 que corta. A app envia duas páginas por cada folha 15×20 cm nos modos de duas fotos; o driver/printer reconhece o formato `…x2` como *multiple layout*, imprime as duas imagens na mesma folha 15×20 cm e corta-a em duas fotografias de 10×15 cm (uma por fotografia), sem cortes manuais.
- **Número ímpar de fotos** (modos de duas fotos): a última foto é repetida para completar o par (o *multiple layout* funciona sempre aos pares); sai uma segunda cópia impressa e cortada pela impressora. No modo 15×20 não há duplicação.
- **Trabalhos mistos:** no modo Automático, cada par escolhe lado a lado (fotos verticais) ou empilhado (fotos horizontais); pares mistos ficam lado a lado. A orientação maioritária das páginas define o formato do trabalho (`PR (4x6)x2` ou `(6x4)x2`); as páginas da outra orientação são desenhadas rodadas 90° dentro da página física, para que a fotografia saia sempre certa depois de cortada (basta rodá-la na mão, como em qualquer impressão 4×6″ de rolo). A pré-visualização do sistema pode mostrar essas páginas rodadas.
- **Impressora:** a app **pré-seleciona a Citizen CY-02** quando o driver está instalado (procura uma fila `Citizen CY`, `CY-02`, …). Se não houver nenhuma CY instalada, mantém o comportamento genérico: páginas 4×6″/6×8″ comuns em qualquer impressora (útil para testes, p.ex. com uma Epson).

---

## Funcionalidades

- **Adicionar fotografias** por arrastar e largar na janela (ficheiros ou pastas), pelo botão *Adicionar fotografias* (`⌘O`) ou abrindo imagens com a app no Finder.
- Formatos: JPEG, PNG, HEIC/HEIF, TIFF, BMP, GIF, WebP e JP2. A **orientação EXIF** é respeitada automaticamente.
- **Disposição:**
  - **Lado a lado** (predefinido) — duas fotos verticais 10×15 cm por folha 15×20 cm (formato `PR (4x6)x2`);
  - **Empilhadas** — duas fotos horizontais 15×10 cm por folha 15×20 cm (formato `(6x4)x2`);
  - **15×20** — uma fotografia por folha, impressa em **15×20 cm inteira** (vertical 15×20 cm para fotos verticais, horizontal 20×15 cm para fotos horizontais; formato `(6x8)`);
  - **Automático** — escolhe par a par: lado a lado para fotos verticais, empilhado para fotos horizontais (em pares mistos, lado a lado).
- **Sempre sem margens (borderless):** as fotografias enchem a sua área de bordo a bordo; se a proporção da foto diferir da do papel, o excesso é recortado ao centro.
- **Pré-visualização fiel** de cada tira virtual de 15×20 cm (par de fotos individuais) ou de cada folha 15×20 cm, com uma linha tracejada apenas no ecrã a separar as duas fotos do par (nunca é impressa), e resumo da poupança (fotos → folhas 15×20 cm equivalentes).
- **Rodar** fotos 90°, **reordenar** (arrastar na lista ou menu de contexto *Mover para cima/baixo*), **remover** e **limpar**.
- **Imprimir** (`⌘P`) através do diálogo nativo do macOS, já com a impressora Citizen CY-02 e o papel certo pré-selecionados (ex.: `PR (4x6)x2`), sem margens e a 100 %, uma página por fotografia, e um painel de lembrete no topo com o papel a confirmar e a explicação do corte automático. A impressora e as opções do driver escolhidas ficam memorizadas.
- **Exportar PDF** (`⇧⌘E`): uma página por fotografia impressa — 4×6″/6×4″ (fotos 10×15 cm) ou 6×8″/8×6″ (fotos 15×20 cm) — a 600 dpi e JPEG de alta qualidade, pronta a arquivar ou a imprimir.
- **Actualizações automáticas** (Sparkle 2.11): a app verifica as releases do GitHub, descarrega e instala novas versões em segundo plano; item *Verificar Actualizações…* no menu da aplicação e controlos na janela **Definições** (`⌘,`).
- **Marca mamfo.net**: ícone da app, logótipo «mamfo.net SOFTWARE» na barra lateral e nas Definições, rodapé «© 2026 mamfo.net Software» no painel «Acerca de» e ligações para [mamfo.net](https://mamfo.net) na Ajuda e nas Definições.
- As preferências (disposição) são memorizadas entre sessões.

---

## Requisitos

- macOS 14 (Sonoma) ou posterior — Apple Silicon ou Intel.
- Impressora **Citizen CY-02** com o **driver macOS da Citizen** instalado (o pacote oficial `CY.ppd` 1.0.2) e o rolo de papel de 6″ (ex.: **CY-MS68-A5**, 15×20 cm) carregado.
- Para compilar: **Command Line Tools** (`swiftc`) e acesso à Internet na primeira compilação (para descarregar o Sparkle); não é necessário o Xcode completo.
- Ligação à Internet para as actualizações automáticas (o repositório é público, por isso o feed e os ficheiros são descarregados sem credenciais).
- A app não usa rede para mais nada nem envia fotografias para lado algum: todo o processamento é local.

---

## Instalar e compilar

A app está instalada neste Mac em `/Applications/CitizenPrint.app`. A partir do código:

```bash
# Na pasta do projeto:
./build.sh            # binário universal (arm64 + x86_64) → dist/CitizenPrint.app
./build.sh --native   # só a arquitectura deste Mac (mais rápido)

# Abrir / instalar:
open dist/CitizenPrint.app
cp -R dist/CitizenPrint.app /Applications/    # substitui a versão instalada
```

O script `build.sh`:

1. descarrega o **Sparkle 2.11.0** para `vendor/` (com verificação SHA-256) se ainda não existir;
2. lê a versão e o build de `version.env` (ou das variáveis `VERSION` / `BUILD`);
3. compila com `swiftc`, liga e embute `Sparkle.framework` em `Contents/Frameworks/` (com rpath `@executable_path/../Frameworks`);
4. ajusta `CFBundleShortVersionString`, `CFBundleVersion`, `CFBundleIdentifier` e `SUFeedURL` no `Info.plist`;
5. assina a app em modo *ad-hoc* (o `Sparkle.framework` mantém a assinatura original) e verifica a assinatura.

Como a assinatura é *ad-hoc* (não notarizada), se copiar a app para outro Mac abra-a com **botão direito → Abrir** na primeira vez. As actualizações do Sparkle são autenticadas pela assinatura **EdDSA** do arquivo (não depende de certificado Apple Developer).

Testes automáticos do motor de composição (sem interface gráfica):

```bash
./Tests/run_tests.sh
```

Correm **239 verificações** (emparelhamento, disposição automática, folha inteira 15×20, páginas individuais 4×6″/6×4″, deteção da Citizen CY-02 e formatos múltiplos `PR (4x6)x2` / `(6x4)x2` / `(6x8)`, rotação, EXIF, preenchimento sem bordas, divisória da pré-visualização, páginas físicas rodadas, PDF, presets de impressão, ficheiros inválidos) e gravam imagens de verificação em `build/test-output/`.

---

## Como usar

1. Ligue a Citizen CY-02, carregue o rolo de 6″ (15×20 cm) e confirme que o driver está instalado em *Definições do Sistema → Impressoras e Scanners*.
2. Abra o **CitizenPrint** e adicione as fotografias (arraste-as para a janela, use *Adicionar fotografias…* ou `⌘O`).
3. Escolha a disposição em **Disposição** (Lado a lado, Empilhadas, 15×20 ou Automático) e confirme na pré-visualização que cada tira/folha tem as fotos que quer. Use *Rodar 90°* e *Mover para cima/baixo* para ajustar.
4. Clique **Imprimir** (`⌘P`). O botão indica o número de fotografias que vão ser impressas (ex.: **Imprimir 6 fotos**) ou de folhas 15×20 cm no modo 15×20.
5. No diálogo de impressão do macOS confirme:
   - **Impressora:** Citizen CY-02 (a app já a pré-seleciona quando o driver está instalado);
   - **Tamanho do papel:** o indicado no lembrete — **PR (4x6)x2** nas fotos verticais, **(6x4)x2** nas fotos horizontais (modos de duas fotos), ou **(6x8)** no modo 15×20. Estes são os papéis de disposição múltipla do driver da CY-02;
   - **Sem margens** e **escala 100 %** (não active “ajustar ao papel”);
   - Qualidade (*300 x 300dpi* / *600 x 600dpi*), acabamento (*Glossy* / *Matte*) e cor definem-se nas opções do driver (*Printer Features* / *Effect*), dentro do próprio diálogo; mantenha **Border = Disable** (sem margens) e **2inch cut = Disable**.
6. Clique **Imprimir**. A CY-02 imprime duas fotografias 10×15 cm por cada folha 15×20 cm e **corta a folha em duas fotografias individuais** — não é preciso cortar nada à mão. No modo 15×20 sai uma fotografia 15×20 cm (ou 20×15 cm) por folha, cortada pela impressora no fim.

> **Dica:** a app já entrega o tamanho de página e o formato múltiplo corretos. Na primeira impressão com a CY-02, confirme no painel que o papel selecionado é o indicado no lembrete (`PR (4x6)x2`, `(6x4)x2` ou `(6x8)`). Se o driver não o tiver selecionado automaticamente, escolha-o nesse diálogo — a escolha fica guardada para as próximas vezes. No driver da CY-02, a opção *Border* (em *Printer Features*) deve ficar em *Disable* (é o valor por omissão), que corresponde a imprimir sem margens; *2inch cut* deve ficar em *Disable*.

---

## Actualizações automáticas

A app usa o [Sparkle 2.11](https://sparkle-project.org) e actualiza-se a partir das **GitHub Releases** deste repositório:

- `Info.plist`:
  - `SUFeedURL = https://github.com/mamfo/CitizenPrint/releases/latest/download/appcast.xml`
  - `SUPublicEDKey = AQF4dHLqbp8q05VglVgIM5FE9iZPy+lrYVsRXH707VY=` (chave pública Ed25519)
  - `SUEnableAutomaticChecks = true` (verifica automaticamente; intervalo de 24 h)
  - `SUAutomaticallyUpdate = true` e `SUAllowsAutomaticUpdates = true` (descarrega e instala silenciosamente em segundo plano; a instalação ocorre ao fechar a app)
  - `SUVerifyUpdateBeforeExtraction = true` (verifica a assinatura do arquivo antes de o extrair)
- O feed `…/releases/latest/download/appcast.xml` é um *asset* de cada release; o GitHub redirecciona sempre para a release mais recente. Cada `appcast.xml` é gerado pelo `generate_appcast` do Sparkle e contém a assinatura EdDSA do zip e as notas de versão em Markdown.
- O zip da actualização (`CitizenPrint-<versão>.zip`, universal arm64 + x86_64) contém `CitizenPrint.app` na raiz e versões/builds crescentes (`CFBundleVersion` = `sparkle:version`).
- **Definições (`⌘,`)**: ligar/desligar *Verificar actualizações automaticamente* e *Descarregar e instalar automaticamente*; botão *Verificar Actualizações…*; data da última verificação; ligações para o repositório e para mamfo.net. O menu da aplicação tem *Verificar Actualizações…* e o menu Ajuda tem ligações ao website, ao projecto e às versões.
- **Segurança das chaves:** a chave privada EdDSA foi gerada uma única vez e está guardada **fora do repositório**, em `~/.config/citizenprint/sparkle_ed25519_key` (permissões 600) e como *secret* `SPARKLE_ED_PRIVATE_KEY` no GitHub Actions. Nunca é incluída no código nem nos arquivos publicados. Guarde uma cópia de segurança; se a perder, as apps já instaladas deixam de aceitar actualizações assinadas com uma chave nova sem rotação de chaves.

### Publicar uma nova versão

1. Faça as alterações no código e acrescente a secção `## [X.Y.Z] - AAAA-MM-DD` ao `CHANGELOG.md`; faça commit.
2. Execute:

   ```bash
   Scripts/release.sh 1.8.0 "Resumo curto da versão"
   ```

   O script incrementa o `BUILD` em `version.env`, sincroniza o `Info.plist`, faz commit, cria a tag `v1.8.0` e envia tudo para o GitHub.
3. O workflow [`.github/workflows/release.yml`](.github/workflows/release.yml) corre no GitHub Actions: compila a app universal com `./build.sh`, corre os testes, gera o zip, extrai as notas do `CHANGELOG.md`, gera o `appcast.xml` assinado com a chave EdDSA (secret) e cria a GitHub Release `vX.Y.Z` com `CitizenPrint-X.Y.Z.zip` e `appcast.xml`.
4. As apps instaladas detectam a nova release no próximo ciclo de verificação (ou imediatamente em *Verificar Actualizações…*) e actualizam-se sozinhas.

O workflow [`.github/workflows/ci.yml`](.github/workflows/ci.yml) compila e testa em cada push para `main` e em pull requests.

---

## Detalhes técnicos da impressão

- **Formato do trabalho (modos de duas fotos):** uma página por fotografia, com o tamanho de uma foto 10×15 cm; no driver da CY-02 o papel é `PR (4x6)x2` (páginas retrato 297,6 × 442,56 pt) quando o trabalho é em retrato, ou `(6x4)x2` (páginas paisagem 442,56 × 297,6 pt) quando é em paisagem — ambos com orientação *Portrait*, tal como a tabela *Multiple layout* do manual do driver. O driver agrupa cada par de páginas numa folha 15×20 cm e a impressora corta-a em duas fotografias.
- **Formato do trabalho (modo 15×20):** uma página 6×8″ por fotografia com o papel `(6x8)` (442,56 × 584,64 pt em retrato; 584,64 × 442,56 pt em paisagem); a impressora corta no fim de cada página (8″ de rolo).
- **Outras impressoras:** se não houver uma Citizen CY instalada, a app usa páginas 4×6″ (288 × 432 pt) ou 6×8″ (432 × 576 pt) comuns, com a orientação lógica; o lembrete do painel indica então `4×6″ (10×15 cm)` ou `6×8″ (15×20 cm)`.
- **Ajuste:** a foto é sempre ampliada para cobrir toda a página/área de bordo a bordo (2:3 nas páginas 4×6″/6×4″; 3:4 nas 6×8″/8×6″), com recorte central do excesso; não existe modo com margens brancas.
- **Integração com o sistema:** `NSPrintOperation` / `NSPrintInfo` com o papel do driver selecionado por `paperName` (nome PPD), margens 0, paginação *clip* (100 %, sem escala, para que o driver nunca encolha a foto com margens), sem centragem e `scalingFactor = 1.0`. Há uma página por fotografia; a vista de impressão desenha cada página a 600 dpi e o sistema entrega-a ao driver.
- **PDF:** uma página por fotografia impressa, com o tamanho e a orientação respetivos (288×432, 432×288, 432×576 ou 576×432 pt), sem margens; as imagens são embutidas em JPEG (qualidade 0,95) para manter o ficheiro leve.
- **Pré-visualização:** as tiras de duas fotos mostram uma linha tracejada a separar as duas fotos do par (apenas no ecrã; nunca é impressa). Não existem marcas de corte impressas nem guias — o corte é feito pela impressora.

---

## Estrutura do projeto

```
.
├── build.sh                     # compila e cria dist/CitizenPrint.app (universal, Sparkle embutido)
├── version.env                  # VERSION e BUILD (incrementado por Scripts/release.sh)
├── CHANGELOG.md                 # notas de versão (origem das release notes e do appcast)
├── README.md
├── .github/workflows/
│   ├── release.yml              # tag v* → build + testes + appcast assinado + GitHub Release
│   └── ci.yml                   # build + testes em push/PR
├── CitizenPrint/
│   ├── Resources/
│   │   ├── Info.plist           # bundle id, tipos de documento, chaves do Sparkle, copyright mamfo.net
│   │   └── AppIcon.icns         # ícone com a marca mamfo.net
│   └── Sources/
│       ├── CitizenPrintApp.swift   # @main, menu, AppDelegate, Sparkle, Settings
│       ├── Brand.swift             # marca mamfo.net: cores, símbolo, logótipo e créditos
│       ├── Updates.swift           # Verificar Actualizações…, janela de Definições
│       ├── Models.swift            # Photo, Sheet, SheetBuilder, PrintPage/PrintPageBuilder (páginas 4×6″/6×8″)
│       ├── PhotoLoader.swift       # carregamento com EXIF, miniaturas, cache de impressão
│       ├── SheetRenderer.swift     # composição Core Graphics (tiras virtuais, páginas individuais, rotação, 600 dpi)
│       ├── PDFExporter.swift       # exportação PDF (uma página por fotografia impressa)
│       ├── PrintController.swift   # formatos CY-02 (PR (4x6)x2 / (6x4)x2 / (6x8)), NSPrintInfo, PrintPagesView, lembrete
│       ├── AppModel.swift          # estado, importação, preferências, impressão, exportação
│       ├── ContentView.swift       # janela centrada no ecrã principal, drag & drop, alertas
│       ├── SidebarView.swift       # lista de fotos, disposição, resumo, botões
│       ├── PreviewViews.swift      # pré-visualização das tiras/folhas, estado vazio, ajuda
│       └── LocalState.swift        # caixas observáveis para estado local das vistas
├── Scripts/
│   ├── fetch_sparkle.sh         # descarrega o Sparkle 2.11.0 (SHA-256 verificado) para vendor/
│   ├── release.sh               # nova versão: version.env + commit + tag + push
│   ├── extract_release_notes.py # extrai a secção do CHANGELOG.md para as release notes
│   └── make_icon.swift          # gerador do ícone com a marca mamfo.net (Core Graphics)
├── Tests/
│   ├── render_tests.swift       # 239 verificações do motor
│   └── run_tests.sh
├── vendor/                      # (gerado, ignorado pelo git) Sparkle.framework + ferramentas
└── dist/                        # (gerado, ignorado pelo git) CitizenPrint.app
```

### Notas de implementação

- O código evita macros SwiftUI (`@State`, `#Preview`), usando `ObservableObject`/`@StateObject`/`LocalState`, para poder ser compilado apenas com as Command Line Tools (o plugin `SwiftUIMacros` só existe com o Xcode completo).
- `Sheet` representa uma **tira virtual de 15×20 cm** (par de fotos ou folha inteira) usada na pré-visualização e no emparelhamento; `PrintPage` representa **uma página física** enviada à impressora. `PrintPageBuilder.pages(from:)` expande cada tira de duas fotos em duas páginas individuais (uma por foto, ignorando metades em branco) e cada folha 15×20 cm numa página 6×8″/8×6″. A app duplica sempre a última foto quando o número é ímpar nos modos de duas fotos, para que todos os pares fiquem completos.
- O desenho é feito em `SheetRenderer`, partilhado entre a pré-visualização, a impressão e a exportação PDF; os testes cobrem as mesmas funções.
- **Marca:** `Brand.swift` define as cores da marca (`#2E6BFF`, `#0B3FC0`, `#FF6A00`, texto `#0B2E6B`), o `BrandMarkView`/`BrandLockup` (desenhados em SwiftUI a partir do `logo-mark.svg` do site) e o `BrandCredit`; `Scripts/make_icon.swift` desenha o mesmo símbolo em Core Graphics para o ícone (`AppIcon.icns`, gerado com `iconutil`/`sips`). A marca também está no `Info.plist` (`NSHumanReadableCopyright`) e nos botões principais (gradiente azul da marca).
- **Driver Citizen CY:** os nomes dos papéis usados pela app foram confirmados no `CY.ppd` oficial (versão 1.0.2): `102x153mmx2` = `PR (4x6)x2`, `153x102mmx2` = `(6x4)x2`, `153x204mm` = `(6x8)`; o manual do driver descreve o *multiple layout* exactamente como duas imagens impressas numa folha 6×8″/15×20 cm e cortadas à saída.
- O Sparkle é ligado com `-F vendor/Sparkle-2.11.0 -framework Sparkle` e `-Xlinker -rpath -Xlinker @executable_path/../Frameworks`; o framework é copiado com `ditto` para preservar symlinks e assinatura.

---

## Limitações e notas

- **Hardware:** o desenvolvimento e os testes foram feitos sem uma Citizen CY-02 ligada a este Mac. A lógica do driver foi confirmada no `CY.ppd` 1.0.2 e no manual oficiais (nomes dos papéis, dimensões, orientações e *multiple layout*); o motor de composição, as páginas 4×6″/6×4″/6×8″/8×6″, a exportação PDF, o diálogo de impressão nativo (testado com uma impressora Epson como predefinição do sistema, com o fallback para papéis 4×6″/6×8″) e a app completa estão validados. Na primeira impressão real com a CY-02, confirme no painel que a impressora é a Citizen CY-02 e que o papel indicado no lembrete está selecionado (`PR (4x6)x2`, `(6x4)x2` ou `(6x8)`); a app guarda a configuração para as próximas vezes e pré-seleciona a CY-02 sempre que a encontra instalada.
- **Corte:** o corte por fotografia é feito pela CY-02 usando os papéis `…x2` do driver (duas imagens por folha 15×20 cm). Mantenha a opção **2inch cut** do driver em *Disable* (é o valor por omissão) para que o corte seja apenas entre fotografias de 10×15 cm.
- **Número ímpar:** nos modos de duas fotos a última foto sai sempre duas vezes (duas cópias individuais), porque o *multiple layout* da CY-02 imprime e corta aos pares.
- **Formato das células (sempre sem margens):** no modo *Lado a lado*, fotos horizontais são recortadas para páginas verticais 10×15 cm; no modo *Empilhadas*, fotos verticais são recortadas para páginas horizontais 15×10 cm. O modo *Automático* evita isso escolhendo a disposição adequada a cada par. No modo **15×20**, o papel tem proporção 3:4 (diferente dos 2:3 das fotos 10×15 cm), pelo que a foto é recortada ~11 % no lado maior para encher a folha. A pré-visualização mostra sempre o resultado antes de imprimir.
- O mesmo ficheiro não é adicionado duas vezes à lista (fotografias repetidas são ignoradas com aviso).
- Fechar a janela termina a app; a lista de fotos não é guardada entre sessões (as preferências, a configuração de impressão e as definições de actualização são).
- A assinatura da app é *ad-hoc* (sem conta Apple Developer). O Sparkle aceita actualizações autenticadas por EdDSA; se a app for instalada noutro Mac, poderá ser necessário abrir com *botão direito → Abrir* na primeira vez.
- O repositório tem de continuar **público** para que o feed e os downloads das releases funcionem sem credenciais nas apps instaladas.
- Papel e fita recomendados: mídia genuína Citizen **CY-MS68-A5** (rolo de 6″, 15×20 cm, 350 folhas 15×20 cm ou 700 fotos 4×6″ por rolo) — com esta app dá até 700 fotos 10×15 cm por rolo (duas por cada folha 15×20 cm).
