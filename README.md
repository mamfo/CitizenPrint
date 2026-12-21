# FotoPrint

> A app chamava-se **CitizenPrint**; o repositório no GitHub mantém o nome `mamfo/CitizenPrint` para preservar as actualizações e os links. O identificador interno da app (`pt.citizenprint.app`) foi mantido para continuidade das actualizações Sparkle, preferências e licenças; os dados antigos em `~/Library/Application Support/CitizenPrint` são migrados automaticamente para `~/Library/Application Support/FotoPrint` na primeira execução. Em instalações antigas actualizadas via Sparkle (que actualiza no próprio sítio e mantém o nome antigo da pasta), a app renomeia automaticamente `/Applications/CitizenPrint.app` para `/Applications/FotoPrint.app`, relança-se e termina a instância antiga.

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
- **Modo Evento (fotografias por número)**: alternável com o modo Fotografias no topo da barra lateral (requer licença activa):
  - iniciar um evento com nome — todas as fotografias impressas ficam registadas no total desse evento; terminar o evento grava os totais num ficheiro **CSV** ou **JSON** (pronto para folha de cálculo ou futura integração CRM) e arquiva o evento em `~/Library/Application Support/FotoPrint/eventos.json`;
  - escolher a pasta das fotografias numeradas e escrever os números (um por linha; linhas inválidas são ignoradas; **números repetidos são aceites e contam como cópias adicionais** — ex.: `101`, `101`, `102` imprime duas cópias da foto 101 e uma da 102);
  - **Folha demo 15×20 cm na horizontal (20×15 cm)**: imprime todas as fotografias numeradas da pasta em folhas 15×20 cm na horizontal no papel `(6x8)` da CY-02, com **9 miniaturas por folha (3 colunas × 3 linhas)** e o **número da fotografia** em destaque (etiqueta azul) por baixo de cada miniatura, **sem cabeçalho** (a grelha ocupa a página desde a margem superior). As folhas demo não contam como fotografias impressas no evento;
  - **Renomear fotos…** renomeia os ficheiros originais dessa pasta, por ordem natural do nome, para números sequenciais sem zeros à esquerda (`1.jpg`, `2.jpg`, …), com número inicial configurável, mantendo as extensões; é pedida confirmação antes de alterar os nomes e os números escritos são limpos;
  - correspondência **exacta** pelo número inteiro sem zeros à esquerda nem prefixos: `101.jpg`, `101.JPG`, `101.jpeg`… correspondem a `101`; `0101.jpg` ou `IMG_0101.jpg` **não** correspondem; a procura é feita na raiz da pasta nas extensões suportadas;
  - grelha central com as fotografias encontradas e as que faltam assinaladas a vermelho, contagem `N de M fotografia(s) seleccionadas` e lista de números em falta;
  - painel *Fotos Impressas* com o histórico do evento (`Fotos | Hora | Total`), total impresso, apagar registo individual, *Eliminar registos* com confirmação e duplo clique para repor os números no editor;
  - a impressão usa o mesmo pipeline da CY-02 (2 fotos 10×15 cm por folha ou 15×20 cm), só regista o evento depois de a impressão ser confirmada e limpa os números após sucesso;
  - **Simular impressão (teste)**: botão *Simular impressão* na barra lateral (e menu *Ficheiro → Simular Impressão (teste)…*) regista as fotografias escolhidas no evento e no histórico sem abrir o diálogo de impressão nem enviar nada para a impressora; o registo fica no histórico com a etiqueta laranja `simulada`, conta para os totais do evento e a exportação JSON identifica-o com `"simulada": true`. Pode ser apagado como qualquer outro registo.
- **Licenciamento**: a app instala-se e funciona em **modo limitado** sem licença (até 2 fotografias por trabalho; o modo Evento, a exportação PDF e as actualizações automáticas ficam bloqueados). A licença é um código assinado com **Ed25519** e bloqueado ao **número de série do Mac**; active-a em **Definições** (`⌘,`), onde também pode copiar o número de série do seu Mac e remover a licença.
- **Actualizações automáticas** (Sparkle 2.11): a app verifica as releases do GitHub, descarrega e instala novas versões em segundo plano, **apenas com licença activa**; item *Verificar Actualizações…* no menu da aplicação e controlos na janela **Definições** (`⌘,`).
- **Marca mamfo.net**: ícone próprio da app (uma folha 15×20 cm com duas fotografias 10×15 cm lado a lado, a linha tracejada laranja de corte e a ranhura de uma impressora fotográfica com o «M» mamfo, sobre o gradiente azul → laranja da marca), logótipo «mamfo.net SOFTWARE» na barra lateral e nas Definições, rodapé «© 2026 mamfo.net Software» no painel «Acerca de» e ligações para [mamfo.net](https://mamfo.net) na Ajuda e nas Definições.
- As preferências (disposição, modo e pasta do evento) são memorizadas entre sessões.

---

## Requisitos

- macOS 14 (Sonoma) ou posterior — Apple Silicon ou Intel.
- Impressora **Citizen CY-02** com o **driver macOS da Citizen** instalado (o pacote oficial `CY.ppd` 1.0.2) e o rolo de papel de 6″ (ex.: **CY-MS68-A5**, 15×20 cm) carregado.
- Para compilar: **Command Line Tools** (`swiftc`) e acesso à Internet na primeira compilação (para descarregar o Sparkle); não é necessário o Xcode completo.
- Ligação à Internet para as actualizações automáticas (o repositório é público, por isso o feed e os ficheiros são descarregados sem credenciais).
- A app usa a rede apenas para as actualizações Sparkle e para consultar a **lista pública assinada de licenças canceladas** no GitHub (`licencas-revogadas.txt`); não envia fotografias nem dados para lado algum: todo o processamento é local.

---

## Instalar e compilar

A app está instalada neste Mac em `/Applications/FotoPrint.app`. A partir do código:

```bash
# Na pasta do projeto:
./build.sh            # binário universal (arm64 + x86_64) → dist/FotoPrint.app
./build.sh --native   # só a arquitectura deste Mac (mais rápido)

# Abrir / instalar:
open dist/FotoPrint.app
cp -R dist/FotoPrint.app /Applications/    # substitui a versão instalada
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

Correm **419 verificações** (emparelhamento, disposição automática, folha inteira 15×20, páginas individuais 4×6″/6×4″, deteção da Citizen CY-02 e formatos múltiplos `PR (4x6)x2` / `(6x4)x2` / `(6x8)`, rotação, EXIF, preenchimento sem bordas, divisória da pré-visualização, páginas físicas rodadas, PDF, presets de impressão, ficheiros inválidos, números/ficheiros do modo Evento incluindo cópias repetidas, renomeação de fotografias para números incluindo colisões e erros, folha demo horizontal 15×20 sem cabeçalho com 9 miniaturas numeradas por folha e paginação, migração de dados CitizenPrint → FotoPrint, arquivo e exportação CSV/JSON de eventos com cópias e impressões simuladas, validação de licenças Ed25519 e bloqueio ao número de série do Mac, listas assinadas de revogações, modo limitado) e gravam imagens de verificação em `build/test-output/`.

---

## Como usar

1. Ligue a Citizen CY-02, carregue o rolo de 6″ (15×20 cm) e confirme que o driver está instalado em *Definições do Sistema → Impressoras e Scanners*.
2. Abra o **FotoPrint** e adicione as fotografias (arraste-as para a janela, use *Adicionar fotografias…* ou `⌘O`).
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

## Modo Evento (fotografias por número)

1. Escolha **Eventos** no seletor no topo da barra lateral (requer licença activa).
2. No início do trabalho, escreva o nome do evento e clique **Iniciar evento**. O evento fica activo e todos os registos de impressão são contados no seu total.
3. Clique **Selecionar pasta…** e escolha a pasta com as fotografias na raiz.
   - Se os ficheiros tiverem nomes de câmara (por exemplo `IMG_0001.JPG`, `IMG_0002.JPG`…), clique **Renomear fotos…**, indique o número inicial (por exemplo `1` ou `101`) e confirme. A app renomeia os originais dessa pasta, por ordem natural do nome, para `1.jpg`, `2.jpg`, … sem zeros à esquerda (mantendo a extensão); depois escreva os números.
   - Se já estiverem numerados, não é preciso renomear. Não são aceites zeros à esquerda nem prefixos: `0101.jpg` e `IMG_0101.jpg` não correspondem a `101`.
   - Para mostrar as fotografias ao cliente, clique **Folha demo 15×20 · 9 miniaturas** (barra lateral, por cima de *Imprimir*): a app imprime todas as fotografias numeradas da pasta em folhas 15×20 cm na horizontal (20×15 cm, papel `(6x8)`), 9 miniaturas numeradas por folha (3×3), com o número de cada foto em destaque. As folhas demo não são contadas no evento.
4. Escreva os números das fotografias escolhidas, um por linha. **Repita o mesmo número para cópias adicionais** (ex.: `101`, `101`, `102` imprime duas cópias da foto 101 e uma da 102). A grelha mostra as encontradas com miniatura (incluindo as cópias repetidas) e as que faltam a vermelho; a barra lateral indica os números em falta (únicos) e o resumo `N de M fotografia(s) seleccionadas` (cada cópia conta).
5. Clique **Imprimir** (ou `⌘P`), confirme o alerta e conclua o diálogo de impressão. A impressão fica registada no histórico do evento (painel direito) só depois de confirmada — com os números escolhidos, hora e total — e os números são limpos para o cliente seguinte. Para testar o fluxo sem impressora, use **Simular impressão**: regista o mesmo tipo de entrada (marcada `simulada`), sem enviar nada para a impressora nem abrir o painel de impressão.
6. O painel **Fotos Impressas** permite duplo clique para repor os números de um registo no editor, apagar um registo individual ou *Eliminar registos* (com confirmação).
7. No fim, clique **Terminar evento…** e confirme. Escolha onde guardar os totais e o formato (CSV ou JSON). O evento é então fechado e arquivado.

**Ficheiros exportados no fim do evento:**

- **CSV** — uma linha de totais: `evento_id,evento,inicio,fim,total_fotos,total_impressoes` (datas ISO 8601; o nome do evento é escapado segundo RFC 4180).
- **JSON** — documento estruturado para futura integração com CRM:
  `schema` (`citizenprint.evento.v1`), `id`, `nome`, `inicio`, `fim`, `total_fotos`, `total_impressoes` e `impressoes` (cada sessão com `id`, `data`, `numeros` e, quando aplicável, `simulada: true` para impressões simuladas de teste). Os totais incluem as cópias repetidas e as impressões simuladas.
- O arquivo interno fica em `~/Library/Application Support/FotoPrint/eventos.json`; o histórico do evento activo é guardado no mesmo ficheiro.

O total do evento conta os números de fotografias impressos, **incluindo cópias repetidas** (cada linha escrita é uma fotografia/cópia; o histórico e a exportação preservam as repetições, ex.: `101,101,102` com total 3). Nos modos de duas fotos, a cópia extra que completa um par ímpar (comportamento normal da CY-02) não é contada como uma fotografia adicional.

---

## Licenças e modo limitado

- **Sem licença** a app instala-se e funciona com funcionalidade limitada: pode adicionar fotografias, pré-visualizar e imprimir até **2 fotografias por trabalho**. O modo **Evento**, a **exportação PDF** e as **actualizações automáticas** ficam bloqueados. A barra lateral mostra o aviso *Limitado* / *Modo limitado · activar licença…*.
- **Licença activa** desbloqueia todo o modo Evento, a exportação PDF, impressões sem limite e as actualizações automáticas. A ativação faz-se em **Definições** (`⌘,`): copie o **número de série deste Mac** mostrado aí, cole o código de licença recebido e clique **Ativar licença**.
- **Segurança:** cada licença é um código `CP1.<payload>.<assinatura>` assinado com **Ed25519** (CryptoKit) e contém o titular, o número de série da licença, o número de série do Mac (`hardware`) e a validade (permanente ou expiração opcional). A app valida a assinatura com a chave pública embutida em `LicenseCore.swift` e recusa licenças de outro Mac, alteradas ou expiradas.
- **Cancelamento / revogações:** o FotoPrint consulta no GitHub a lista assinada `licencas-revogadas.txt` (Ed25519, chave pública da app), guarda uma cópia em `~/Library/Application Support/FotoPrint/revogadas.txt` e recusa licenças cujo número de licença conste dessa lista ("Esta licença foi cancelada."): a licença activa passa a inválida (modo limitado) e a ativação do código é rejeitada. Offline usa a última lista descarregada; a lista é actualizada pelo **FotoPrint Licenças**.
- **Actualizações:** o Sparkle só é iniciado e só recebe o feed quando existe uma licença activa; sem licença o item *Verificar Actualizações…* fica desactivado e as verificações automáticas são desligadas.
- A licença guardada está em `~/Library/Application Support/FotoPrint/licenca.txt`. Em **Definições → Licença**, a licença activa tem os botões **Trocar licença…** (colar um código novo, por exemplo reemitido com o titular alterado; a licença actual só é substituída depois de o novo código ser validado) e **Remover licença**.

### Emitir licenças (ferramenta local)

A chave privada Ed25519 de licenciamento fica **fora do repositório**, em `~/.config/citizenprint/license_ed25519_key` (permissões 600) — guarde uma cópia de segurança e nunca a publique. A chave pública correspondente está em `CitizenPrint/Sources/LicenseCore.swift` (`LicenseToken.defaultPublicKeyBase64`).

```bash
# Gerar um novo par de chaves (só se ainda não existir; --force substitui)
Scripts/license.sh keygen

# Emitir uma licença permanente para um Mac (use --this-mac para o número de série local)
Scripts/license.sh issue --name "Cliente Exemplo" --mac "C02XXXXXXXX" --serial CP-2026-0001

# Emitir uma licença válida por 365 dias, imprimindo só o código
Scripts/license.sh issue --name "Cliente Exemplo" --this-mac --days 365 --token-only

# Inspeccionar um código e verificar a assinatura
Scripts/license.sh inspect "CP1.…"
```

Se substituir a chave privada com `keygen`, actualize `LicenseToken.defaultPublicKeyBase64` no código da app e recompile — as licenças emitidas com a chave antiga deixam de ser aceites.

### Gerir licenças: app **FotoPrint Licenças**

Foi criada uma app macOS própria para gerar e gerir as licenças: `dist/FotoPrint Licenças.app` (cópia em `/Applications/FotoPrint Licenças.app`; compilar com `./Scripts/build_license_app.sh`, código em `LicenseManagerApp/`). Tem ícone próprio — uma **chave dourada** `#E7B86A` com uma pequena objetiva no arco, sobre o mesmo quadrado escuro `#1C1917` do FotoPrint — gerado por `Scripts/make_license_icon.swift` para `LicenseManagerApp/Resources/AppIcon.icns`.

- **Gerar:** titular, número de série do Mac, número de licença (sugerido automaticamente: `CP-<ano>-<sequência>`) e validade (permanente ou N dias) → **Gerar licença**. O código `CP1.…` fica logo visível e selecionável, com botão **Copiar código**.
- **Lista de licenças geradas:** mostra número, titular, Mac, data, validade e estado (**Ativa**, **Cancelada** ou **Expirada**), com as ações **Copiar**, **Editar** (botão visível em cada linha), **Cancelar** (com confirmação) e **Reativar**.
- **Editar / reemitir:** o botão **Editar** (lápis) permite alterar o **titular**, o **número de série do Mac** e a **validade** (permanente ou data) de uma licença já emitida, mantendo o mesmo número de licença. A app reemite um novo código assinado com os dados alterados; o código anterior continua tecnicamente válido até expirar (se precisar de o invalidar, cancele a licença e emita uma nova com outro número).
- **Cancelar:** marca a licença como cancelada, gera uma nova lista assinada com as licenças canceladas e tenta publicá-la no GitHub (`mamfo/CitizenPrint`, ficheiro `licencas-revogadas.txt`) usando o GitHub CLI (`gh`) autenticado neste Mac (o botão **Publicar revogações** permite repetir/forçar a publicação). Se `gh` não estiver disponível, a lista assinada fica em `~/Library/Application Support/FotoPrintLicencas/revogadas.txt` e é indicado o caminho; o FotoPrint também aceita uma cópia local em `~/Library/Application Support/FotoPrint/revogadas.txt`.
- **Registo:** as licenças emitidas ficam guardadas em `~/Library/Application Support/FotoPrintLicencas/registro.json`; a app usa a mesma chave privada em `~/.config/citizenprint/license_ed25519_key`. A chave privada nunca é incluída na app nem no repositório.
- **No FotoPrint:** depois de publicada a lista de revogações, a licença cancelada deixa de ser aceite na verificação seguinte (ao abrir a app ou em *Verificar Actualizações…* actualiza a lista; offline usa a última lista em cache). A app passa ao modo limitado e as actualizações ficam bloqueadas para essa licença.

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
- O zip da actualização (`FotoPrint-<versão>.zip`, universal arm64 + x86_64) contém `FotoPrint.app` na raiz e versões/builds crescentes (`CFBundleVersion` = `sparkle:version`).
- **Definições (`⌘,`)**: ligar/desligar *Verificar actualizações automaticamente* e *Descarregar e instalar automaticamente*; botão *Verificar Actualizações…*; data da última verificação; ligações para o repositório e para mamfo.net. O menu da aplicação tem *Verificar Actualizações…* e o menu Ajuda tem ligações ao website, ao projecto e às versões.
- **Segurança das chaves:** a chave privada EdDSA foi gerada uma única vez e está guardada **fora do repositório**, em `~/.config/citizenprint/sparkle_ed25519_key` (permissões 600) e como *secret* `SPARKLE_ED_PRIVATE_KEY` no GitHub Actions. Nunca é incluída no código nem nos arquivos publicados. Guarde uma cópia de segurança; se a perder, as apps já instaladas deixam de aceitar actualizações assinadas com uma chave nova sem rotação de chaves.

### Publicar uma nova versão

1. Faça as alterações no código e acrescente a secção `## [X.Y.Z] - AAAA-MM-DD` ao `CHANGELOG.md`; faça commit.
2. Execute:

   ```bash
   Scripts/release.sh 1.8.0 "Resumo curto da versão"
   ```

   O script incrementa o `BUILD` em `version.env`, sincroniza o `Info.plist`, faz commit, cria a tag `v1.8.0` e envia tudo para o GitHub.
3. O workflow [`.github/workflows/release.yml`](.github/workflows/release.yml) corre no GitHub Actions: compila a app universal com `./build.sh`, corre os testes, gera o zip, extrai as notas do `CHANGELOG.md`, gera o `appcast.xml` assinado com a chave EdDSA (secret) e cria a GitHub Release `vX.Y.Z` com `FotoPrint-X.Y.Z.zip` e `appcast.xml`.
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
├── build.sh                     # compila e cria dist/FotoPrint.app (universal, Sparkle embutido)
├── version.env                  # VERSION e BUILD (incrementado por Scripts/release.sh)
├── CHANGELOG.md                 # notas de versão (origem das release notes e do appcast)
├── README.md
├── .github/workflows/
│   ├── release.yml              # tag v* → build + testes + appcast assinado + GitHub Release
│   └── ci.yml                   # build + testes em push/PR
├── licencas-revogadas.txt       # lista assinada (CPR1) de licenças canceladas, consultada pelo FotoPrint
├── CitizenPrint/                # pasta de código histórico (o produto compilado chama-se FotoPrint)
│   ├── Resources/
│   │   ├── Info.plist           # bundle id, tipos de documento, chaves do Sparkle, copyright mamfo.net
│   │   └── AppIcon.icns         # ícone: folha com 2 fotos 10×15 + linha de corte a sair da impressora (marca mamfo.net)
│   └── Sources/
│       ├── CitizenPrintApp.swift   # @main, menu, AppDelegate, atualizações, Definições
│       ├── Brand.swift             # marca mamfo.net: cores, símbolo, logótipo e créditos
│       ├── Updates.swift           # Sparkle condicionado à licença, Definições (licença + actualizações)
│       ├── LicenseCore.swift       # licenças Ed25519, validação, bloqueio ao Mac, política do modo limitado
│       ├── LicenseManager.swift    # número de série do Mac (IOKit), activação e persistência da licença
│       ├── Models.swift            # Photo, Sheet, SheetBuilder, PrintPage/PrintPageBuilder (páginas 4×6″/6×8″)
│       ├── PhotoLoader.swift       # carregamento com EXIF, miniaturas, cache de impressão
│       ├── PhotoNumbering.swift    # parsing/resolução de números e renomeação exacta para 1.jpg, 2.jpg…
│       ├── EventModels.swift       # eventos, histórico de impressões, arquivo eventos.json, exportação CSV/JSON
│       ├── SheetRenderer.swift     # composição Core Graphics (tiras virtuais, páginas individuais, rotação, 600 dpi)
│       ├── DemoSheetRenderer.swift # folha demo horizontal 15×20 cm: 9 miniaturas por folha (3×3) com número da foto
│       ├── PDFExporter.swift       # exportação PDF (uma página por fotografia impressa)
│       ├── PrintController.swift   # formatos CY-02 (PR (4x6)x2 / (6x4)x2 / (6x8)), NSPrintInfo, PrintPagesView, lembrete
│       ├── AppModel.swift          # estado, importação, preferências, eventos, impressão, exportação, alertas
│       ├── ContentView.swift       # janela centrada no ecrã principal, drag & drop, alertas
│       ├── SidebarView.swift       # seletor Fotografias/Eventos, lista de fotos, disposição, resumo, botões
│       ├── EventViews.swift        # modo Evento: barra lateral, grelha de números, histórico e modos bloqueados
│       ├── PreviewViews.swift      # pré-visualização das tiras/folhas, estado vazio, ajuda
│       └── LocalState.swift        # caixas observáveis para estado local das vistas
├── Scripts/
│   ├── fetch_sparkle.sh         # descarrega o Sparkle 2.11.0 (SHA-256 verificado) para vendor/
│   ├── release.sh               # nova versão: version.env + commit + tag + push
│   ├── extract_release_notes.py # extrai a secção do CHANGELOG.md para as release notes
│   ├── make_icon.swift          # gerador do ícone FotoPrint (câmara dourada do website; PNG ou .icns)
│   ├── make_license_icon.swift  # gerador do ícone da app FotoPrint Licenças (chave dourada; PNG ou .icns)
│   ├── license.sh               # utilitário local de licenças (compila/corre license_tool.swift)
│   ├── license_tool.swift       # keygen / issue / inspect de licenças Ed25519
│   └── build_license_app.sh     # compila a app «FotoPrint Licenças» (gestor/gerador de licenças) para dist/
├── LicenseManagerApp/
│   ├── Resources/Info.plist
│   └── Sources/
│       ├── LicenseAdminApp.swift   # interface da app FotoPrint Licenças (gerar, listar, cancelar, publicar)
│       └── LicenseAdminModel.swift # registo, geração, cancelamento e publicação de revogações via gh
├── Tests/
│   ├── render_tests.swift       # 419 verificações do motor, eventos, cópias, simulação, folha demo, renomeação e licenças
│   └── run_tests.sh
├── vendor/                      # (gerado, ignorado pelo git) Sparkle.framework + ferramentas
└── dist/                        # (gerado, ignorado pelo git) FotoPrint.app e «FotoPrint Licenças.app»
```

### Notas de implementação

- O código evita macros SwiftUI (`@State`, `#Preview`), usando `ObservableObject`/`@StateObject`/`LocalState`, para poder ser compilado apenas com as Command Line Tools (o plugin `SwiftUIMacros` só existe com o Xcode completo).
- `Sheet` representa uma **tira virtual de 15×20 cm** (par de fotos ou folha inteira) usada na pré-visualização e no emparelhamento; `PrintPage` representa **uma página física** enviada à impressora. `PrintPageBuilder.pages(from:)` expande cada tira de duas fotos em duas páginas individuais (uma por foto, ignorando metades em branco) e cada folha 15×20 cm numa página 6×8″/8×6″. A app duplica sempre a última foto quando o número é ímpar nos modos de duas fotos, para que todos os pares fiquem completos.
- O desenho é feito em `SheetRenderer`, partilhado entre a pré-visualização, a impressão e a exportação PDF; os testes cobrem as mesmas funções.
- **Marca:** `Brand.swift` define as cores da marca (`#2E6BFF`, `#0B3FC0`, `#FF6A00`, texto `#0B2E6B`), o `BrandMarkView`/`BrandLockup` (desenhados em SwiftUI a partir do `logo-mark.svg` do site) e o `BrandCredit`. O ícone (`AppIcon.icns`) é gerado por `Scripts/make_icon.swift` em Core Graphics e reproduz o símbolo do website **fotoestudio.mamfo.net** (`favicon.svg`): câmara dourada `#E7B86A` (anel da objetiva, ponto central, corpo superior e flash) sobre quadrado escuro `#1C1917` com cantos arredondados, no enquadramento de ícone macOS com margem transparente e sombra suave. Para regenerar: `swiftc -O Scripts/make_icon.swift -o build/make_icon && ./build/make_icon CitizenPrint/Resources/AppIcon.icns` (o script gera também o `.iconset` e chama `iconutil`; com um caminho `.png` grava apenas o PNG 1024×1024). A marca também está no `Info.plist` (`NSHumanReadableCopyright`) e nos botões principais (gradiente azul da marca).
- **Driver Citizen CY:** os nomes dos papéis usados pela app foram confirmados no `CY.ppd` oficial (versão 1.0.2): `102x153mmx2` = `PR (4x6)x2`, `153x102mmx2` = `(6x4)x2`, `153x204mm` = `(6x8)`; o manual do driver descreve o *multiple layout* exactamente como duas imagens impressas numa folha 6×8″/15×20 cm e cortadas à saída.
- O Sparkle é ligado com `-F vendor/Sparkle-2.11.0 -framework Sparkle` e `-Xlinker -rpath -Xlinker @executable_path/../Frameworks`; o framework é copiado com `ditto` para preservar symlinks e assinatura.

---

## Limitações e notas

- **Hardware:** o desenvolvimento e os testes foram feitos sem uma Citizen CY-02 ligada a este Mac. A lógica do driver foi confirmada no `CY.ppd` 1.0.2 e no manual oficiais (nomes dos papéis, dimensões, orientações e *multiple layout*); o motor de composição, as páginas 4×6″/6×4″/6×8″/8×6″, a exportação PDF, o diálogo de impressão nativo (testado com uma impressora Epson como predefinição do sistema, com o fallback para papéis 4×6″/6×8″) e a app completa estão validados. Na primeira impressão real com a CY-02, confirme no painel que a impressora é a Citizen CY-02 e que o papel indicado no lembrete está selecionado (`PR (4x6)x2`, `(6x4)x2` ou `(6x8)`); a app guarda a configuração para as próximas vezes e pré-seleciona a CY-02 sempre que a encontra instalada.
- **Corte:** o corte por fotografia é feito pela CY-02 usando os papéis `…x2` do driver (duas imagens por folha 15×20 cm). Mantenha a opção **2inch cut** do driver em *Disable* (é o valor por omissão) para que o corte seja apenas entre fotografias de 10×15 cm.
- **Número ímpar:** nos modos de duas fotos a última foto sai sempre duas vezes (duas cópias individuais), porque o *multiple layout* da CY-02 imprime e corta aos pares.
- **Formato das células (sempre sem margens):** no modo *Lado a lado*, fotos horizontais são recortadas para páginas verticais 10×15 cm; no modo *Empilhadas*, fotos verticais são recortadas para páginas horizontais 15×10 cm. O modo *Automático* evita isso escolhendo a disposição adequada a cada par. No modo **15×20**, o papel tem proporção 3:4 (diferente dos 2:3 das fotos 10×15 cm), pelo que a foto é recortada ~11 % no lado maior para encher a folha. A pré-visualização mostra sempre o resultado antes de imprimir.
- O mesmo ficheiro não é adicionado duas vezes à lista (fotografias repetidas são ignoradas com aviso).
- Fechar a janela termina a app; a lista de fotos e os números por escrever não são guardados entre sessões (as preferências, a pasta do evento, o evento activo/arquivado em `eventos.json`, a licença e a configuração de impressão são).
- **Licenciamento:** o bloqueio da licença baseia-se na assinatura Ed25519 e no número de série do Mac; o **cancelamento** usa uma lista assinada publicada em `licencas-revogadas.txt` no GitHub e consultada pelo FotoPrint (com cache local para uso offline). A app é distribuída com assinatura *ad-hoc* (código aberto), pelo que a protecção é dissuasora e adequada a clientes normais, não contra engenharia inversa determinada. A chave privada de licenciamento nunca deve ser commitada; guarde uma cópia de segurança em `~/.config/citizenprint/license_ed25519_key`.
- **Modo Evento:** os números são procurados apenas na raiz da pasta escolhida, em nomes exactamente numéricos sem zeros à esquerda nem prefixos (`101.jpg` sim; `0101.jpg`/`IMG_0101.jpg` não). Cada linha escrita é uma fotografia/cópia: **números repetidos são aceites e preservados** (grelha, histórico, total do evento e exportação CSV/JSON) para o cliente poder pedir 2 ou mais cópias da mesma foto; a lista de «Não encontradas» mostra cada número em falta uma só vez. A correspondência de extensões segue a ordem de preferência (`jpg`, `jpeg`, `png`, `heic`, `heif`, `tif`, `tiff`, `bmp`, `gif`, `webp`, `jp2`). A **impressão simulada** regista as fotos escolhidas como se fossem impressas (conta no histórico e nos totais; etiqueta `simulada` e `"simulada": true` no JSON), sem abrir o diálogo de impressão nem enviar nada para a impressora; os ficheiros antigos de `eventos.json` sem o campo `simulated` continuam a ser lidos como impressões reais. **Renomear fotos…** altera os nomes originais dos ficheiros de imagem na raiz da pasta (ignora outras extensões e subpastas), por ordem natural do nome, para números sequenciais a partir do número escolhido, mantendo a extensão; usa uma renomeação em duas fases (sem sobrescrever ficheiros) e para imediatamente se houver conflito com um ficheiro/pasta externo. A operação não tem «desfazer» — faça cópia se precisar dos nomes originais. A **folha demo 15×20 cm** usa todas as fotografias numeradas da raiz da pasta (ordenadas pelo número), uma página 8×6″ horizontal (20×15 cm) por cada 9 miniaturas (3×3), com o número de cada foto numa etiqueta azul e **sem cabeçalho** (a grelha começa a 20 pt do topo); imprime no papel `(6x8)` da CY-02 na horizontal (ou 8×6″ genérico) e não entra no total/histórico do evento. O evento activo e os eventos terminados ficam em `~/Library/Application Support/FotoPrint/eventos.json`; o ficheiro de totais só é gravado quando termina o evento.
- A assinatura da app é *ad-hoc* (sem conta Apple Developer). O Sparkle aceita actualizações autenticadas por EdDSA; se a app for instalada noutro Mac, poderá ser necessário abrir com *botão direito → Abrir* na primeira vez.
- O repositório tem de continuar **público** para que o feed e os downloads das releases funcionem sem credenciais nas apps instaladas.
- Papel e fita recomendados: mídia genuína Citizen **CY-MS68-A5** (rolo de 6″, 15×20 cm, 350 folhas 15×20 cm ou 700 fotos 4×6″ por rolo) — com esta app dá até 700 fotos 10×15 cm por rolo (duas por cada folha 15×20 cm).
