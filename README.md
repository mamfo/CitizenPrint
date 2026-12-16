# CitizenPrint

**Um produto [mamfo.net](https://mamfo.net) Software** — a identidade visual da app usa a marca mamfo.net (símbolo em gradiente azul → laranja com o «M» branco) no ícone, na barra lateral, nas Definições, no painel «Acerca de» e na Ajuda.

App nativa para macOS para a impressora fotográfica **Citizen Systems CY-02** (impressora de rolo com **cortador automático**), pensada para imprimir **duas fotografias 10×15 cm por cada 15×20 cm de rolo** — a app envia cada fotografia como uma **página individual 4×6″ (10×15 cm)** e é a impressora que executa o corte de cada foto — ou, em alternativa, **uma fotografia 15×20 cm inteira por folha** (modo **15×20**, página 6×8″).

Com duas fotos por cada 15×20 cm de rolo obtém **duas fotografias 10×15 cm** em vez de uma, poupando até **metade do papel e da fita de sublimação**: com 8 fotos gasta o rolo equivalente a 4 folhas 15×20 cm em vez de 8.

- Repositório: <https://github.com/mamfo/CitizenPrint>
- Releases e versões: <https://github.com/mamfo/CitizenPrint/releases>
- Feed de actualizações: <https://github.com/mamfo/CitizenPrint/releases/latest/download/appcast.xml>

---

## Como é que a impressão funciona (corte pela impressora)

A CY-02 imprime num rolo de 6″ (152,4 mm) de largura e tem um cortador incorporado que corta o papel depois de **cada página** recebida. A app tira partido disso:

- **Lado a lado, Empilhadas e Automático (fotos 10×15 cm)** — cada fotografia segue para a impressora como uma **página individual de 4×6″ (101,6 × 152,4 mm)** com a fotografia a ocupar toda a página, sem margens. A CY-02 imprime, **corta essa fotografia** e só depois imprime a seguinte. Duas fotografias = duas páginas 4×6″ = 8″ de rolo (o mesmo que uma folha 15×20 cm), mas saem como **duas fotografias individuais de 10×15 cm**, já cortadas, sem trabalho manual.
  - **Lado a lado** (predefinido): cada foto é impressa na vertical, **10×15 cm** (página 4×6″). Na pré-visualização, as duas fotos de cada par aparecem lado a lado numa tira virtual de 15×20 cm.
  - **Empilhadas**: cada foto é impressa na horizontal, **15×10 cm** (página 6×4″). Na pré-visualização, as duas fotos de cada par aparecem empilhadas.
  - **Automático**: escolhe par a par — lado a lado para fotos verticais, empilhadas para fotos horizontais (pares mistos ficam lado a lado). Se um trabalho misturar páginas verticais (4×6″) e horizontais (6×4″), a orientação maioritária define a página do trabalho e as restantes são rodadas 90° dentro da página; a fotografia física sai sempre com o tamanho e a orientação corretos.
- **15×20 (foto inteira)** — cada fotografia segue como **uma página 6×8″ (15×20 cm)** ou 8×6″ (20×15 cm), conforme a orientação da foto; a impressora corta no fim de cada página (8″ de rolo). Sem linha de corte.

A app já entrega ao sistema a **página do tamanho certo (4×6″ ou 6×8″)**, sem margens, escala 100 % e uma página por fotografia. No diálogo de impressão basta confirmar o papel correspondente (ver [Como usar](#como-usar)); a impressora corta cada foto automaticamente.

---

## Funcionalidades

- **Adicionar fotografias** por arrastar e largar na janela (ficheiros ou pastas), pelo botão *Adicionar fotografias* (`⌘O`) ou abrindo imagens com a app no Finder.
- Formatos: JPEG, PNG, HEIC/HEIF, TIFF, BMP, GIF, WebP e JP2. A **orientação EXIF** é respeitada automaticamente.
- **Disposição:**
  - **Lado a lado** (predefinido) — fotos verticais 10×15 cm; duas por cada 15×20 cm de rolo, cada uma na sua página 4×6″, cortadas pela impressora;
  - **Empilhadas** — fotos horizontais 15×10 cm; duas por cada 15×20 cm de rolo, cada uma na sua página 6×4″, cortadas pela impressora;
  - **15×20** — uma fotografia por folha, impressa em **15×20 cm inteira**: na vertical (15×20 cm) para fotos verticais, na horizontal (20×15 cm) para fotos horizontais; a impressora corta no fim da página;
  - **Automático** — escolhe par a par: lado a lado para fotos verticais, empilhadas para fotos horizontais (em pares mistos, lado a lado).
- **Sempre sem margens (borderless):** as fotografias enchem a página de bordo a bordo; se a proporção da foto diferir da do papel, o excesso é recortado simetricamente ao centro.
- **Número ímpar de fotos** (modos de duas fotos): duplicar a última foto para completar o par (sai uma segunda cópia impressa e cortada pela impressora), ou deixar a segunda metade em branco (não é enviada nenhuma página em branco).
- **Pré-visualização fiel** de cada tira virtual de 15×20 cm (pares de fotos individuais) ou de cada folha 15×20 cm, com uma linha tracejada apenas no ecrã a separar as duas fotos do par (nunca é impressa), e resumo da poupança (fotos → folhas 15×20 cm equivalentes).
- **Rodar** fotos 90°, **reordenar** (arrastar na lista ou menu de contexto *Mover para cima/baixo*), **remover** e **limpar**.
- **Imprimir** (`⌘P`) através do diálogo nativo do macOS, com a página certa já configurada (4×6″ nos modos de duas fotos; 6×8″ no modo 15×20), sem margens, escala 100 %, uma página por fotografia, e um painel de lembrete no topo com o papel a confirmar. A impressora e as opções do driver escolhidas ficam memorizadas.
- **Exportar PDF** (`⇧⌘E`): uma página por fotografia impressa — 4×6″/6×4″ (fotos 10×15 cm) ou 6×8″/8×6″ (fotos 15×20 cm) — a 600 dpi e JPEG de alta qualidade, pronta a arquivar ou a imprimir.
- **Actualizações automáticas** (Sparkle 2.11): a app verifica as releases do GitHub, descarrega e instala novas versões em segundo plano; item *Verificar Actualizações…* no menu da aplicação e controlos na janela **Definições** (`⌘,`).
- **Marca mamfo.net**: ícone da app, logótipo «mamfo.net SOFTWARE» na barra lateral e nas Definições, rodapé «© 2026 mamfo.net Software» no painel «Acerca de» e ligações para [mamfo.net](https://mamfo.net) na Ajuda e nas Definições.
- As preferências (disposição, opções) são memorizadas entre sessões.

---

## Requisitos

- macOS 14 (Sonoma) ou posterior — Apple Silicon ou Intel.
- Impressora **Citizen CY-02** com o **driver macOS da Citizen** instalado e o rolo de papel de 6″ (ex.: **CY-MS68-A5**, 15×20 cm) carregado.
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

Correm **220 verificações** (emparelhamento, disposição automática, folha inteira 15×20, páginas individuais 4×6″/6×4″ e cortes pela impressora, rotação, EXIF, preenchimento sem bordas, divisória da pré-visualização, páginas físicas rodadas, PDF, presets de impressão, ficheiros inválidos) e gravam imagens de verificação em `build/test-output/`.

---

## Como usar

1. Ligue a Citizen CY-02, carregue o rolo de 6″ (15×20 cm) e confirme que o driver está instalado em *Definições do Sistema → Impressoras e Scanners*.
2. Abra o **CitizenPrint** e adicione as fotografias (arraste-as para a janela, use *Adicionar fotografias…* ou `⌘O`).
3. Escolha a disposição em **Disposição** (Lado a lado, Empilhadas, 15×20 ou Automático) e confirme na pré-visualização que cada tira/folha tem as fotos que quer. Use *Rodar 90°* e *Mover para cima/baixo* para ajustar.
4. Clique **Imprimir** (`⌘P`). O botão indica o número de fotografias que vão ser impressas (ex.: **Imprimir 6 fotos**) ou de folhas 15×20 cm no modo 15×20.
5. No diálogo de impressão do macOS confirme:
   - **Impressora:** Citizen CY-02;
   - **Tamanho do papel:** **4×6″ / 10×15 cm (PC)** nos modos de duas fotos (Lado a lado, Empilhadas, Automático), ou **6×8″ / 15×20 cm (2PC)** no modo 15×20;
   - **Sem margens** e **escala 100 %** (não active “ajustar ao papel”);
   - Qualidade (*High Speed* / *High Quality*), acabamento (*Glossy* / *Matte*), cores e opções de corte definem-se nas opções do driver, dentro do próprio diálogo.
6. Clique **Imprimir**. A CY-02 imprime e **corta cada fotografia individualmente** — não é preciso cortar nada à mão. Nos modos de duas fotos saem duas fotografias 10×15 cm (ou 15×10 cm) por cada 8″ de rolo; no modo 15×20 sai uma fotografia 15×20 cm (ou 20×15 cm) por cada 8″ de rolo.

> **Dica:** a app já entrega o tamanho de página correto (4×6″ ou 6×8″) e a orientação ao sistema. Na primeira impressão com a CY-02, confirme no painel que o papel selecionado é o indicado no lembrete (4×6″/10×15 cm nos modos de duas fotos; 6×8″/15×20 cm no modo 15×20). Se o driver não o tiver selecionado automaticamente, escolha-o nesse diálogo — a escolha fica guardada para as próximas vezes. Se o seu driver tiver uma opção específica de impressão sem margens/borderless ou de corte, deixe o corte automático ativo.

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
   Scripts/release.sh 1.5.0 "Resumo curto da versão"
   ```

   O script incrementa o `BUILD` em `version.env`, sincroniza o `Info.plist`, faz commit, cria a tag `v1.5.0` e envia tudo para o GitHub.
3. O workflow [`.github/workflows/release.yml`](.github/workflows/release.yml) corre no GitHub Actions: compila a app universal com `./build.sh`, corre os testes, gera o zip, extrai as notas do `CHANGELOG.md`, gera o `appcast.xml` assinado com a chave EdDSA (secret) e cria a GitHub Release `vX.Y.Z` com `CitizenPrint-X.Y.Z.zip` e `appcast.xml`.
4. As apps instaladas detectam a nova release no próximo ciclo de verificação (ou imediatamente em *Verificar Actualizações…*) e actualizam-se sozinhas.

O workflow [`.github/workflows/ci.yml`](.github/workflows/ci.yml) compila e testa em cada push para `main` e em pull requests.

---

## Detalhes técnicos da impressão

- Rolo: **6″ (152,4 mm) de largura**; cada página impressa é cortada pela CY-02.
- **Fotos individuais 10×15 cm** → páginas **4×6″** (288×432 pt = 101,6×152,4 mm) para fotos verticais ou **6×4″** (432×288 pt) para fotos horizontais; a 600 dpi: 2400×3600 px ou 3600×2400 px. Duas páginas 4×6″ = 8″ de rolo = uma folha 15×20 cm; o par é mostrado lado a lado ou empilhado na pré-visualização (tira virtual), mas cada foto é enviada e cortada individualmente.
- **Foto 15×20 cm inteira** → página **6×8″** (432×576 pt) ou 8×6″ (576×432 pt); a 600 dpi: 3600×4800 px ou 4800×3600 px.
- **Automático / trabalhos mistos:** a orientação maioritária das páginas define a orientação do trabalho (`NSPrintInfo.orientation`); as páginas com a outra orientação são desenhadas rodadas 90° dentro da página física, para que a fotografia saia sempre correta depois de cortada. A pré-visualização do sistema pode mostrar essas páginas rodadas; no papel saem certas (basta rodar a fotografia na mão, como em qualquer impressão 4×6″ de rolo).
- **Sempre sem margens (borderless):** a foto é sempre ampliada para cobrir a página inteira, de bordo a bordo (2:3 nas páginas 4×6″/6×4″; 3:4 nas páginas 6×8″/8×6″) e o excesso é recortado simetricamente ao centro. Não existe modo com margens brancas.
- **Integração com o sistema:** `NSPrintOperation` / `NSPrintInfo` com `paperSize` 288×432 pt (4×6″) ou 432×576 pt (6×8″) conforme o tipo de trabalho, orientação conforme a maioria, margens 0, paginação *clip* (100 %, sem escala, para que o driver nunca encolha a foto com margens), sem centragem e `scalingFactor = 1.0`. Há uma página por fotografia; a vista de impressão desenha cada página a 600 dpi e o sistema entrega-a ao driver, que a corta.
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
│       ├── PrintController.swift   # NSPrintInfo 4×6″/6×8″, PrintPagesView, painel de lembrete
│       ├── AppModel.swift          # estado, importação, preferências, impressão, exportação
│       ├── ContentView.swift       # janela, drag & drop, alertas
│       ├── SidebarView.swift       # lista de fotos, opções, resumo, botões
│       ├── PreviewViews.swift      # pré-visualização das tiras/folhas, estado vazio, ajuda
│       └── LocalState.swift        # caixas observáveis para estado local das vistas
├── Scripts/
│   ├── fetch_sparkle.sh         # descarrega o Sparkle 2.11.0 (SHA-256 verificado) para vendor/
│   ├── release.sh               # nova versão: version.env + commit + tag + push
│   ├── extract_release_notes.py # extrai a secção do CHANGELOG.md para as release notes
│   └── make_icon.swift          # gerador do ícone com a marca mamfo.net (Core Graphics)
├── Tests/
│   ├── render_tests.swift       # 220 verificações do motor
│   └── run_tests.sh
├── vendor/                      # (gerado, ignorado pelo git) Sparkle.framework + ferramentas
└── dist/                        # (gerado, ignorado pelo git) CitizenPrint.app
```

### Notas de implementação

- O código evita macros SwiftUI (`@State`, `#Preview`), usando `ObservableObject`/`@StateObject`/`LocalState`, para poder ser compilado apenas com as Command Line Tools (o plugin `SwiftUIMacros` só existe com o Xcode completo).
- `Sheet` representa uma **tira virtual de 15×20 cm** (par de fotos ou folha inteira) usada na pré-visualização e no emparelhamento; `PrintPage` representa **uma página física** enviada à impressora. `PrintPageBuilder.pages(from:)` expande cada tira de duas fotos em duas páginas individuais 4×6″/6×4″ (uma por foto, ignorando metades em branco e duplicando a última foto quando necessário) e cada folha 15×20 cm numa página 6×8″/8×6″.
- O desenho é feito em `SheetRenderer`, partilhado entre a pré-visualização, a impressão e a exportação PDF; os testes cobrem as mesmas funções.
- **Marca:** `Brand.swift` define as cores da marca (`#2E6BFF`, `#0B3FC0`, `#FF6A00`, texto `#0B2E6B`), o `BrandMarkView`/`BrandLockup` (desenhados em SwiftUI a partir do `logo-mark.svg` do site) e o `BrandCredit`; `Scripts/make_icon.swift` desenha o mesmo símbolo em Core Graphics para o ícone (`AppIcon.icns`, gerado com `iconutil`/`sips`). A marca também está no `Info.plist` (`NSHumanReadableCopyright`) e nos botões principais (gradiente azul da marca).
- O Sparkle é ligado com `-F vendor/Sparkle-2.11.0 -framework Sparkle` e `-Xlinker -rpath -Xlinker @executable_path/../Frameworks`; o framework é copiado com `ditto` para preservar symlinks e assinatura.

---

## Limitações e notas

- **Hardware:** o desenvolvimento e os testes foram feitos sem uma Citizen CY-02 ligada. Foram validados o motor de composição, as páginas individuais 4×6″/6×4″ e 6×8″/8×6″, a exportação PDF, o diálogo de impressão nativo (com uma impressora Epson como predefinição do sistema, usando exatamente as mesmas APIs — o painel mostra todas as páginas individuais que serão impressas e cortadas) e a app completa. Se o driver da CY-02 usar nomes ou dimensões de papel ligeiramente diferentes, confirme/escolha **4×6″ / 10×15 cm (PC)** nos modos de duas fotos ou **6×8″ / 15×20 cm (2PC)** no modo 15×20, no diálogo de impressão; a app memoriza a impressora e as definições do driver. O corte por página é feito pela própria CY-02 (cortador automático); se o driver tiver uma opção de corte, mantenha-a ativa.
- **Formato das células (sempre sem margens):** no modo *Lado a lado*, fotos horizontais são recortadas para páginas verticais 10×15 cm; no modo *Empilhadas*, fotos verticais são recortadas para páginas horizontais 15×10 cm. O modo *Automático* evita isso escolhendo a disposição adequada a cada par. No modo **15×20**, o papel tem proporção 3:4 (diferente dos 2:3 das fotos 10×15 cm), pelo que a foto é recortada ~11 % no lado maior para encher a folha. A pré-visualização mostra sempre o resultado antes de imprimir.
- O mesmo ficheiro não é adicionado duas vezes à lista (fotografias repetidas são ignoradas com aviso).
- Fechar a janela termina a app; a lista de fotos não é guardada entre sessões (as preferências, a configuração de impressão e as definições de actualização são).
- A assinatura da app é *ad-hoc* (sem conta Apple Developer). O Sparkle aceita actualizações autenticadas por EdDSA; se a app for instalada noutro Mac, poderá ser necessário abrir com *botão direito → Abrir* na primeira vez.
- O repositório tem de continuar **público** para que o feed e os downloads das releases funcionem sem credenciais nas apps instaladas.
- Papel e fita recomendados: mídia genuína Citizen **CY-MS68-A5** (rolo de 6″, 15×20 cm, 350 folhas 15×20 cm ou 700 fotos 4×6″ por rolo) — com esta app dá até 700 fotos 10×15 cm por rolo (duas por cada 15×20 cm de rolo).
