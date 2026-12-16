# CitizenPrint

**Um produto [mamfo.net](https://mamfo.net) Software** — a identidade visual da app usa a marca mamfo.net (símbolo em gradiente azul → laranja com o «M» branco) no ícone, na barra lateral, nas Definições, no painel «Acerca de» e na Ajuda.

App nativa para macOS que compõe **duas fotografias de 10×15 cm numa única folha de 15×20 cm (6×8″)** para a impressora fotográfica **Citizen Systems CY-02** e envia a folha completa para impressão sem margens — lado a lado (predefinido), empilhadas ou escolhendo automaticamente a melhor disposição para cada par. Também pode imprimir **uma fotografia 15×20 cm inteira por folha** (modo **15×20**).

Com duas fotos por folha obtém **duas fotografias 10×15 cm por cada folha 15×20 cm** (e não uma), poupando até **metade do papel e da fita de sublimação**: com 8 fotos gasta 4 folhas em vez de 8, com 7 fotos gasta 4 folhas em vez de 7.

- Repositório: <https://github.com/mamfo/CitizenPrint>
- Releases e versões: <https://github.com/mamfo/CitizenPrint/releases>
- Feed de actualizações: <https://github.com/mamfo/CitizenPrint/releases/latest/download/appcast.xml>

---

## Funcionalidades

- **Adicionar fotografias** por arrastar e largar na janela (ficheiros ou pastas), pelo botão *Adicionar fotografias* (`⌘O`) ou abrindo imagens com a app no Finder.
- Formatos: JPEG, PNG, HEIC/HEIF, TIFF, BMP, GIF, WebP e JP2. A **orientação EXIF** é respeitada automaticamente.
- **Disposição por folha:**
  - **Lado a lado** (predefinido) — duas fotos verticais 10×15 cm na horizontal, com corte vertical ao meio;
  - **Empilhadas** — duas fotos horizontais 15×10 cm na vertical, com corte horizontal ao meio;
  - **15×20** — uma fotografia por folha, impressa em **15×20 cm inteira**: na vertical (15×20 cm) para fotos verticais, na horizontal (20×15 cm) para fotos horizontais; sem linha de corte;
  - **Automático** — escolhe folha a folha: lado a lado para fotos verticais, empilhadas para fotos horizontais (em pares mistos, lado a lado).
- **Ajuste:** *Preencher as células / a folha* (recorte central, sangria total) ou *Caber inteira* (foto completa com margens brancas).
- **Número ímpar de fotos** (modos de duas fotos): duplicar a última foto para completar a folha, ou deixar a segunda metade em branco.
- **Guia de corte tracejada** apenas no ecrã (nunca é impressa) e **marcas de corte impressas** opcionais (pequenos traços de 3 mm nos bordos da linha de corte).
- **Pré-visualização fiel** de cada folha 15×20 cm e resumo da poupança (fotos → folhas).
- **Rodar** fotos 90°, **reordenar** (arrastar na lista ou menu de contexto *Mover para cima/baixo*), **remover** e **limpar**.
- **Imprimir** (`⌘P`) através do diálogo nativo do macOS, já pré-configurado para papel 6×8″/15×20 cm, sem margens, escala 100 %, uma página por folha, com um painel de lembrete no topo. A impressora e as opções do driver escolhidas ficam memorizadas.
- **Exportar PDF** (`⇧⌘E`): uma página 15×20 cm por folha (600 dpi, JPEG de alta qualidade), pronta a arquivar ou a imprimir manualmente.
- **Actualizações automáticas** (Sparkle 2.11): a app verifica as releases do GitHub, descarrega e instala novas versões em segundo plano; item *Verificar Actualizações…* no menu da aplicação e controlos na janela **Definições** (`⌘,`).
- As preferências (disposição, opções) são memorizadas entre sessões.
- **Marca mamfo.net**: ícone da app, logótipo «mamfo.net SOFTWARE» na barra lateral e nas Definições, rodapé «© 2026 mamfo.net Software» no painel «Acerca de» e ligações para [mamfo.net](https://mamfo.net) na Ajuda e nas Definições.

---

## Requisitos

- macOS 14 (Sonoma) ou posterior — Apple Silicon ou Intel.
- Impressora **Citizen CY-02** com o **driver macOS da Citizen** instalado e o rolo de papel **15×20 cm (6×8″ / 2PC)** carregado.
- Para compilar: **Command Line Tools** (`swiftc`) e acesso à Internet na primeira compilação (para descarregar o Sparkle); não é necessário o Xcode completo.
- Ligação à Internet para as actualizações automáticas (o repositório é público, por isso o feed e os ficheiros são descarregados sem credenciais).
- A app não usa rede para mais nada nem envia fotografias para lado algum: todo o processamento é local.

---

## Instalar e compilar

A app já está instalada neste Mac em `/Applications/CitizenPrint.app`. A partir do código:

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

Correm 155 verificações (emparelhamento, disposição automática, folha inteira 15×20, rotação, EXIF, modos de ajuste, marcas de corte, páginas físicas rodadas, PDF, presets de impressão, ficheiros inválidos) e gravam imagens de verificação em `build/test-output/`.

---

## Como usar

1. Ligue a Citizen CY-02, carregue o rolo **15×20 cm** e confirme que o driver está instalado em *Definições do Sistema → Impressoras e Scanners*.
2. Abra o **CitizenPrint** e adicione as fotografias (arraste-as para a janela, use *Adicionar fotografias…* ou `⌘O`).
3. Escolha a disposição em **Disposição** (Lado a lado, Empilhadas, 15×20 ou Automático) e confirme na pré-visualização que cada folha tem as fotos que quer. Use *Rodar 90°* e *Mover para cima/baixo* para ajustar.
4. Opcionalmente ative **Imprimir marcas de corte** (traz pequenos traços nos bordos para ajudar no corte; disponível apenas nos modos de duas fotos por folha).
5. Clique **Imprimir N folhas** (`⌘P`).
6. No diálogo de impressão do macOS confirme:
   - **Impressora:** Citizen CY-02;
   - **Tamanho do papel:** 15×20 cm / 6×8″ (2PC);
   - **Sem margens** e **escala 100 %** (não active “ajustar ao papel”);
   - Qualidade (*High Speed* / *High Quality*), acabamento (*Glossy* / *Matte*) e correção de cor definem-se nas opções do driver, dentro do próprio diálogo.
7. Clique **Imprimir**. Nos modos de duas fotos, cada folha 15×20 cm sai com as duas fotos 10×15 cm; corte ao meio pela linha central (guia tracejada no ecrã / marcas nos bordos) para obter duas fotografias. No modo **15×20**, cada folha sai com uma única fotografia 15×20 cm (ou 20×15 cm), sem corte.

> **Dica:** a app já entrega o papel 6×8″ e a orientação correta ao sistema. Na primeira impressão com a CY-02, verifique no painel que o tamanho de papel é 15×20 cm (6×8″). Se o driver não o tiver selecionado automaticamente, escolha-o nesse diálogo — a escolha fica guardada para as próximas vezes. Se o seu driver tiver uma opção específica de impressão sem margens/borderless, ative-a.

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
- O zip da actualização (`CitizenPrint-<versão>.zip`, universal arm64 + x86_64) tem de conter `CitizenPrint.app` na raiz e versões/builds crescentes (`CFBundleVersion` = `sparkle:version`).
- **Definições (`⌘,`)**: ligar/desligar *Verificar actualizações automaticamente* e *Descarregar e instalar automaticamente*; botão *Verificar Actualizações…*; ligação para o repositório. O menu da aplicação tem *Verificar Actualizações…* e o menu Ajuda tem ligações ao projecto e às versões.
- **Segurança das chaves:** a chave privada EdDSA foi gerada uma única vez e está guardada **fora do repositório**, em `~/.config/citizenprint/sparkle_ed25519_key` (permissões 600) e como *secret* `SPARKLE_ED_PRIVATE_KEY` no GitHub Actions. Nunca é incluída no código nem nos arquivos publicados. Guarde uma cópia de segurança; se a perder, as apps já instaladas deixam de aceitar actualizações assinadas com uma chave nova sem rotação de chaves.

### Publicar uma nova versão

1. Faça as alterações no código e acrescente a secção `## [X.Y.Z] - AAAA-MM-DD` ao `CHANGELOG.md`; faça commit.
2. Execute:

   ```bash
   Scripts/release.sh 1.2.0 "Resumo curto da versão"
   ```

   O script incrementa o `BUILD` em `version.env`, sincroniza o `Info.plist`, faz commit, cria a tag `v1.2.0` e envia tudo para o GitHub.
3. O workflow [`.github/workflows/release.yml`](.github/workflows/release.yml) corre no GitHub Actions: compila a app universal com `./build.sh`, corre os testes, gera o zip, extrai as notas do `CHANGELOG.md`, gera o `appcast.xml` assinado com a chave EdDSA (secret) e cria a GitHub Release `vX.Y.Z` com `CitizenPrint-X.Y.Z.zip` e `appcast.xml`.
4. As apps instaladas detectam a nova release no próximo ciclo de verificação (ou imediatamente em *Verificar Actualizações…*) e actualizam-se sozinhas.

O workflow [`.github/workflows/ci.yml`](.github/workflows/ci.yml) compila e testa em cada push para `main` e em pull requests.

---

## Como funciona a impressão

- Papel físico: **6×8″ = 152,4 × 203,2 mm** (rolo de 15×20 cm). Duas fotos **4×6″ (101,6 × 152,4 mm)** preenchem-no exatamente.
- **Lado a lado** → página 8×6″ (horizontal) com duas células verticais 4×6″ = duas fotos 10×15 cm. A folha é impressa na horizontal e cortada na vertical.
- **Empilhadas** → página 6×8″ (vertical) com duas células horizontais 6×4″ = duas fotos 15×10 cm. A folha é cortada na horizontal.
- **15×20** → uma única célula do tamanho da folha: página 6×8″ (vertical) para fotos verticais → 15×20 cm, ou página 8×6″ (horizontal) para fotos horizontais → 20×15 cm. O papel 15×20 cm tem proporção 3:4, enquanto as fotos 10×15 cm têm 2:3: com **Preencher**, a foto é recortada ao centro (~11 % do lado maior) para encher a folha; com **Caber inteira**, aparece completa com margens brancas. Não há linha de corte nem marcas.
- **Automático** (só nos modos de duas fotos) escolhe por folha a disposição que aproveita melhor a forma de cada par (uma foto vertical num par misto dá empate e fica lado a lado). Se um trabalho misturar folhas dos dois tipos, as folhas minoritárias são rodadas 90° dentro da página para o trabalho sair numa única operação; a pré-visualização do sistema pode mostrá-las rodadas, mas a folha física sai correta (basta rodá-la na mão para ver as fotos na vertical).
- **Resolução:** cada folha é composta a **600 dpi** (4800×3600 px ou 3600×4800 px, sRGB), usando as fotos originais até 4800 px no lado maior. O driver da CY-02 encarrega-se da conversão para o modo *High Quality* (300×600 dpi) ou *High Speed* (300×300 dpi).
- **Integração com o sistema:** `NSPrintOperation` / `NSPrintInfo` com `paperSize = 432×576 pt` (6×8″), margens 0, paginação *fit*, sem centragem e `scalingFactor = 1.0`. Cada folha é uma página; a vista de impressão desenha a página a 600 dpi e o sistema entrega-a ao driver.
- **PDF:** cada página tem o tamanho e a orientação da folha respetiva (576×432 pt ou 432×576 pt), sem margens; as imagens são embutidas em JPEG (qualidade 0,95) para manter o ficheiro leve (cerca de 2–4 MB por folha com fotos reais).
- **Marcas de corte:** a guia tracejada só existe no ecrã; as marcas impressas (opcionais) são traços claros/escuros de 3 mm nos bordos, centrados na linha de corte, e não atravessam as fotos.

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
│   │   ├── Info.plist           # bundle id, tipos de documento, chaves do Sparkle
│   │   └── AppIcon.icns
│   └── Sources/
│       ├── CitizenPrintApp.swift   # @main, menu, AppDelegate, Sparkle, Settings
│       ├── Brand.swift             # marca mamfo.net: cores, símbolo, logótipo e créditos
│       ├── Updates.swift           # Verificar Actualizações…, janela de Definições
│       ├── Models.swift            # Photo, Sheet, SheetLayout, SheetBuilder (emparelhamento e folha inteira 15×20)
│       ├── PhotoLoader.swift       # carregamento com EXIF, miniaturas, cache de impressão
│       ├── SheetRenderer.swift     # composição Core Graphics (células, folha inteira 15×20, rotação, corte, 600 dpi)
│       ├── PDFExporter.swift       # exportação PDF multipágina
│       ├── PrintController.swift   # NSPrintInfo 6×8″, SheetPrintView, painel de lembrete
│       ├── AppModel.swift          # estado, importação, preferências, impressão, exportação
│       ├── ContentView.swift       # janela, drag & drop, alertas
│       ├── SidebarView.swift       # lista de fotos, opções, resumo, botões
│       ├── PreviewViews.swift      # pré-visualização das folhas, estado vazio, ajuda
│       └── LocalState.swift        # caixas observáveis para estado local das vistas
├── Scripts/
│   ├── fetch_sparkle.sh         # descarrega o Sparkle 2.11.0 (SHA-256 verificado) para vendor/
│   ├── release.sh               # nova versão: version.env + commit + tag + push
│   ├── extract_release_notes.py # extrai a secção do CHANGELOG.md para as release notes
│   └── make_icon.swift          # gerador do ícone com a marca mamfo.net (Core Graphics)
├── Tests/
│   ├── render_tests.swift       # 155 verificações do motor
│   └── run_tests.sh
├── vendor/                      # (gerado, ignorado pelo git) Sparkle.framework + ferramentas
└── dist/                        # (gerado, ignorado pelo git) CitizenPrint.app e zip
```

### Notas de implementação

- O código evita macros SwiftUI (`@State`, `#Preview`), usando `ObservableObject`/`@StateObject`/`LocalState`, para poder ser compilado apenas com as Command Line Tools (o plugin `SwiftUIMacros` só existe com o Xcode completo).
- O desenho das folhas é feito em `SheetRenderer`, partilhado entre a pré-visualização, a impressão e a exportação PDF; os testes cobrem as mesmas funções.
- **Marca:** `Brand.swift` define as cores da marca (`#2E6BFF`, `#0B3FC0`, `#FF6A00`, texto `#0B2E6B`), o `BrandMarkView`/`BrandLockup` (desenhados em SwiftUI a partir do `logo-mark.svg` do site) e o `BrandCredit`; `Scripts/make_icon.swift` desenha o mesmo símbolo em Core Graphics para o ícone (`AppIcon.icns`, gerado com `iconutil`/`sips`). A marca também está no `Info.plist` (`NSHumanReadableCopyright`) e nos botões principais (gradiente azul da marca).
- O Sparkle é ligado com `-F vendor/Sparkle-2.11.0 -framework Sparkle` e `-Xlinker -rpath -Xlinker @executable_path/../Frameworks`; o framework é copiado com `ditto` para preservar symlinks e assinatura.

---

## Limitações e notas

- **Hardware:** o desenvolvimento e os testes foram feitos sem uma Citizen CY-02 ligada. Foram validados o motor de composição, a exportação PDF, o diálogo de impressão nativo (com uma impressora Epson como predefinição do sistema, usando exatamente as mesmas APIs) e a app completa. Se o driver da CY-02 usar nomes ou dimensões de papel ligeiramente diferentes, confirme/escolha **6×8″ / 15×20 cm (2PC)** no diálogo de impressão na primeira utilização; a app memoriza a impressora e as definições do driver.
- **“Caber inteira”** deixa margens brancas dentro da célula (não há desperdício de papel, mas a foto impressa terá margens).
- **Formato das células:** no modo forçado *Lado a lado*, fotos horizontais são recortadas para células verticais 10×15 cm; no modo *Empilhadas*, fotos verticais são recortadas para células horizontais 15×10 cm. O modo *Automático* evita isso escolhendo a disposição adequada a cada par. No modo **15×20**, a folha tem proporção 3:4 (diferente dos 2:3 das fotos 10×15 cm), pelo que *Preencher* recorta ~11 % do lado maior da foto e *Caber inteira* deixa margens brancas. A pré-visualização mostra sempre o resultado antes de imprimir.
- O mesmo ficheiro não é adicionado duas vezes à lista (fotografias repetidas são ignoradas com aviso).
- Fechar a janela termina a app; a lista de fotos não é guardada entre sessões (as preferências, a configuração de impressão e as definições de actualização são).
- A assinatura da app é *ad-hoc* (sem conta Apple Developer). O Sparkle aceita actualizações autenticadas por EdDSA; se a app for instalada noutro Mac, poderá ser necessário abrir com *botão direito → Abrir* na primeira vez.
- O repositório tem de continuar **público** para que o feed e os downloads das releases funcionem sem credenciais nas apps instaladas.
- Papel e fita recomendados: mídia genuína Citizen **CY-MS68-A5** (15×20 cm, 6×8″), 350 folhas por rolo — o que dá até 700 fotos 10×15 cm por rolo com esta app (duas por folha).
