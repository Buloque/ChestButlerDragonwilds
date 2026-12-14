# Memória do Projeto — ChestButler (RuneScape: Dragonwilds)

Este arquivo funciona como memória persistente de todas as descobertas técnicas, decisões de arquitetura e alterações de código feitas no projeto.
**Regra (`AGENTS.md`):** Atualize este arquivo ao final de toda tarefa ou modificação relevante.

---

## Histórico de Alterações

### [Bootstrap Inicial] Setup de Regras, Addons e Especificação
- **O que foi configurado:**
  - Adicionadas regras Ponytail / YAGNI em `.agent/rules/ponytail.md`.
  - Adicionada skill Graphify em `.agents/skills/graphify/`.
  - Configurado servidor MCP `context-mode` em `.vscode/mcp.json`.
  - Criados `AGENTS.md`, `CLAUDE.md` e `AGENT_INSTRUCTIONS.md` com a especificação completa do mod ChestButler para *RuneScape: Dragonwilds*.
  - Definida a stack oficial leve do projeto (~1–3 GB, evitando instalar UE5 completa se possível):
    - **RE-UE4SS:** `https://github.com/UE4SS-RE/RE-UE4SS` (runtime Lua/C++, hooks e dumps de classes/UFunctions).
    - **RuneSchema:** `https://www.curseforge.com/runescape-dragonwilds/ue4ss-mods/runeschema` (+ *RuneSchema Doctor* para definir o Baú Mordomo, plano de construção e receita via JSON em runtime).
    - **RSDWTools:** `https://rsdwtools.com/` (+ *RSDW Dev Kit* para catálogo de IDs de itens/receitas, categorias e saves de QA em `%localappdata%\RSDragonwilds\Saved\`).
- **Próximo passo esperado:**
  - Inspecionar a instalação local de *RuneScape: Dragonwilds*, verificar o formato exato dos schemas do *RuneSchema* e os dumps do *RE-UE4SS*, registrar as descobertas reais aqui em `MEMORY.md` e propor o plano técnico enxuto antes de iniciar a implementação.

### [2026-12-13] Inspeção inicial (somente leitura; nada instalado, baixado ou executado no jogo)

**Instalação local**
- `D:\SteamLibrary\steamapps\common\RSDragonwilds`: appid 1374490, buildid `27268064`, exe `++dominion+hotfix-CL-269512`. Provável patch 1.1.0.2 (inferência).
- Sem UE4SS, RuneSchema ou pasta de mods. Conteúdo em IoStore (`.utoc/.ucas`).
- Jogo **nunca aberto neste PC** (`LastPlayed 0`); `%localappdata%\RSDragonwilds` não existe.
- Ferramentas: Node 26.13.1, Python 3.14.7, git. **Sem Lua.** A pasta do projeto não é um repositório git.

**Achados no jogo (strings do exe e manifesto; presença do nome, NÃO confirma classe dona nem assinatura)**
- Módulo nativo: `/Script/Dominion`.
- Nomes presentes: `InventoryComponent`, `InventoryController`, `BaseBuildingActor`, `InventoryUIAPI`, `WorldActorInventoryUIAPI`, `MoveItem`, `MoveItemBetweenInventories`, `MoveItemBetweenInventoriesAnySlot`, `SplitAndPutStack`, `FillStacks`, `CouldFillStacks`, `Server_FillStacksBetweenInventories`, `Server_SortInventory`, `GetItemFromSlot`, `GetNumItemsInSlot`, `CanAddItemByData`, `MaxSlotCount`, `bSupportsSortAndFillStacks`, `SpudGuid`, `LinkedInventorySubsystem`, `GetLinkedInventoriesForPlayer`, `LinkedStorageRadius`, `GetItemFilterTags`.
- O jogo base já tem baús ligados (linked), craft a partir deles, ordenar, completar pilhas e o "Storage Ledger".
- Assets: `Gameplay/BaseBuilding/Actors/Props/BP_BaseBuilding_Chest{,_Small,_Iron}`, `_PersonalChest`, `_LumberStorage`, `_OreStorage`, `_TextileStorage`; dados de construção `Gameplay/BaseBuilding/Data/BuildingPieces/Furniture/Storage/BUILDPIECE_Chest*`; UI `UI/Container/WBP_Container_MainPanel`, `UI/Inventory/WBP_Inventory_*`, `UI/Inventory/ItemTypeLookupTable`.

**Stack (fontes web; nada testado localmente)**
- UE 5.6 (fontes pré-1.1). UE4SS v4.0.0+ adiciona 5.6; `experimental-latest` = `UE4SS_v4.0.0-40-g69732ea2`. Carregamento na 1.1.0.2 não confirmado. Instala em `RSDragonwilds\Binaries\Win64` (`dwmapi.dll` + `ue4ss\`). Live View "Watch Value" trava o jogo (issue UE4SS #1229).
- RuneSchema 1.0.2 (github.com/gh0sted5456-us/RuneSchema) declara suporte a CL-269512 e exige UE4SS 4.0+. A página CurseForge está parada em 0.7.7.5. **Autoria/relação entre os dois não confirmada: checar antes de baixar.** Doctor 1.0.4 não menciona 1.0.x.
- RuneSchema clona peça de construção (`$Clone`) e altera `MaxSlotCount` por classe; slots próprios para um baú novo parecem exigir um BP cozido (UE 5.6) + `.pak`.
- Nenhuma API de RPC/rede para mods encontrada. Lua não sincroniza estado sozinho.
- RSDWTools: `catalog.json` de itens (id, categoria, maxStack); repositório irmão tem `.usmap` de CL 267676, não do build local.

**Sobreposição com o que já existe**
- Organiser (webstercharly, MIT), ChestFilters (MIT? licença não verificada), Storage Search, Lazy Storage e o Storage Ledger nativo cobrem partes da especificação. ChestFilters mostra UMG criado em Lua dentro da janela do baú (pré-1.1).

**Pendente / riscos:** dump UE4SS para confirmar classes e assinaturas; se convidado em co-op consegue mover itens; estado compartilhado entre jogadores; evento "último jogador fechou"; categorias reais de item. Plano técnico apresentado, aguardando aprovação.

### [2026-12-13] Save de teste lido (somente leitura)

- Usuário criou o mundo **Save Teste** (`Saved\SaveGames\Teste.sav`) e o personagem **Teste** (`Saved\SaveCharacters\Teste.json`), liberados para testes do mod. Backup feito antes de qualquer uso: `qa/save-backup-2026-12-13/`.
- **Requisitos do usuário:** o baú de **freixo** é o modelo do Baú Mordomo; o **baú privado** (`BP_BaseBuilding_PersonalChest_C`) nunca pode ser lido pelo mod (nem listar, extrair, guardar, organizar ou contar).
- **Formato:** `.sav` é SPUD (chunks `SAVE/LVLS/LEVL/SPWN`). Cada baú é um `SPWN`: `ClassID` (uint32, índice na lista `CNIX` do nível) + GUID 16 bytes + propriedades; o inventário é uma string JSON (`Version` 93) com slots `"0".."N"` = `{GUID, ItemData (ID 22 chars), Count?, Durability?, NumUpgradesApplied?}` e `MaxSlotIndex` (maior slot ocupado, **não** a capacidade).
- **4 baús no save:** `BP_BaseBuilding_Chest_Small_C` (5 itens), `BP_BaseBuilding_Chest_C` (10), `BP_BaseBuilding_Crate_C` (9), `BP_BaseBuilding_PersonalChest_C` (vazio). O baú tem `LinkedInventoryComponent`.
- **Inferência a confirmar:** freixo = `BP_BaseBuilding_Chest_Small_C` (escala Small/base/Iron ↔ freixo/carvalho/ferro). Guia web (gamever.io) diz freixo = 32 slots, caixote 16, pessoal 12; não verificado no jogo.
- IDs `ItemData` ainda sem nome/categoria (candidato: `catalog.json` do RSDWTools, não baixado).

### [2026-12-13] domain/ implementada (Fase 1)

- **Arquivos:** `domain/network.lua` (Guardar, Misturar, filtros, `(X livres)`, banner, atalhos de clique, Enviar Tudo, Extrator, Organizar), `domain/search.lua` (busca sem acento), `tests/run.lua`.
- **Rodar:** `& "$env:LOCALAPPDATA\Programs\Lua\bin\lua.exe" tests/run.lua` (Lua 5.4.6, pacote winget `DEVCOM.Lua`, instalado com autorização do usuário).
- **Testes:** 19/19; sorteio repetido com outras 5 sementes e 20 000 rodadas cada.
- **Formato:** planner puro; devolve `{from, from_slot, to, to_slot, count}` ou `{swap=true, ...}`. O adaptador executa um por vez e confere.
- **Contrato do adaptador:** `class` sempre preenchido; baú privado pode ser passado mas não é lido; `chests` nunca inclui o depósito do Mordomo; `capacity` real; `info(item)` com `max_stack`, `category`, `name`.
- **Decisões:** Misturar só preenche depois que todos os itens tentaram baús com o item/categoria; modo desconhecido = bloqueado.
- **A confirmar no spike:** soltar pilha sobre item diferente troca os dois (suposição do `swap`); mover parcial para pilha igual junta.
- **Em aberto com o usuário:** Organizar não junta pilhas entre dois baús dedicados; com Misturar OFF ele ainda compacta os baús Padrão entre si; banner aparece para qualquer sobra, mesmo por falta de baú compatível.
- **Pendente:** adaptador UE4SS, persistência, UI e textos pt-BR/en-US. Nada testado no jogo.

### [2026-12-13] Preparação do spike UE4SS (nada baixado ainda)

- Alvo: `UE4SS_v4.0.0.zip` estável (GitHub UE4SS-RE/RE-UE4SS, 8 758 673 bytes, sha256 `251ad0d1381a241750e036f5918cbf2b5d7ec58ebc608cb2dd09d459d0c81e45`). Plano B se não carregar: `experimental-latest` `v4.0.0-40-g69732ea2`.
- `Win64` sem `dwmapi.dll`/`ue4ss` (nada a sobrescrever); buildid 27268064 inalterado. Desfazer = apagar os dois.
- Backup novo do save: `qa/save-backup-pre-ue4ss/`. Aguardando autorização de download.
- **[2026-12-13] Instalado** (autorizado; SHA-256 conferido): `dwmapi.dll` + `ue4ss\` v4.0.0 em `RSDragonwilds\Binaries\Win64`, configuração padrão. Dumps: `Ctrl+H` (CXXHeaderDump), `Ctrl+J` (ObjectDumper); log em `ue4ss\UE4SS.log`. **Carregamento no jogo ainda não testado.**

### [2026-12-13] Spike: UE4SS carrega e dumps analisados

- UE4SS v4.0.0 carrega na build 27268064 (UE 5.6). Dumps em `...\Win64\ue4ss\` (`CXXHeaderDump\`, `UE4SS_ObjectDump.txt`; este é o que mostra os tipos de retorno).
- Confirmado: `InventoryController:MoveItemBetweenInventories(src, slot, dst, slot) -> bool`, `SplitAndPutStack(src, slot, qtd, dst, slot)`, `MoveItemBetweenInventoriesAnySlot`, `FillStacksBetweenInventories`, `SortInventory` (todos com versão `Server_`).
- Confirmado: `InventoryComponent` (`MaxSlotCount`, `GetItemFromSlot(i)`), `Item` (`Count`, `Durability`, `ItemData`), `ItemData` (`Name`, `Category`, `ItemFilterTags`, `MaxStackSize`, `PersistenceID` = ID do save), `InventorySettings.LinkedStorageRadius`, `LinkedInventoryComponent`.
- **Privacidade:** qualquer baú pode ter `OwnershipComponent.bIsPrivatelyOwned`, não só o pessoal. A sonda não lê nenhum dos dois; regra do mod a confirmar com o usuário.
- **Armadilha:** indexar membro de componente ausente (ex.: `LinkedInventoryComponent` no baú pessoal) derruba o jogo mesmo com `pcall`; sempre checar `IsValid()` antes.
- Sonda somente leitura `spike/ChestButlerProbe/` instalada em `ue4ss\Mods\` (`Ctrl+F8` grava `probe.txt`). Testada só com jogo simulado.
- Falta confirmar movendo itens: soltar pilha sobre item diferente troca? sobre igual junta?

### [2026-12-13] Sonda de leitura rodou no jogo; categorias e sonda de movimento

- **Confirmado no jogo (`probe.txt`):** freixo = `BP_BaseBuilding_Chest_Small_C` (32 slots), carvalho = `Chest_C` (48), caixote = `Crate_C` (16), pessoal = 40 slots (conteúdo não lido). Raio de baús ligados = 3000 unidades (30 m; a especificação fala em 24 m). `DisplayName` dos baús vem vazio. Nomes dos itens vêm em português.
- **Categorias:** as tags do jogo são irregulares; `domain/category.lua` agrupa `Category` + `ItemFilterTags` em comida, poção, arma, armadura (inclui escudo), ferramenta (inclui isca) e material (madeira, processados; minérios/barras ainda não observados). Testes 20/20 com os itens reais.
- **Sonda `Ctrl+F9`** (mesmo mod): move itens entre freixo e carvalho, testa troca/junção/divisão, restaura e grava `move.txt`. Revisada contra os dumps, testada só em jogo simulado; instalada. Backup: `qa/save-backup-pre-move-test/`.

### [2026-12-13] Movimento testado no jogo (parcial)

- **Confirmado:** `MoveItemBetweenInventories` para slot vazio move; sobre item diferente **troca** os dois (o `swap` da `domain/` vale). Retorna `true`, aplicado em menos de 700 ms (solo/host). Baús iguais ao backup depois do teste.
- **Ainda sem registro:** entre baús, `SplitAndPutStack` e junção de pilhas iguais. A 1ª execução terminou, mas uma 2ª apagou o `move.txt` e foi cortada ao fechar o jogo. Sonda agora acrescenta ao arquivo; aguardando nova execução.

### [2026-12-13] Movimento testado no jogo (completo)

- Segunda execução completa (`qa/move.txt`, `restaurado | true`, save igual ao backup): mover entre baús funciona; `SplitAndPutStack(inv, 0, 1, inv, vazio)` separa (sem retorno); mover sobre pilha igual **junta**.
- **Regra do adaptador:** `count` == pilha inteira → `MoveItemBetweenInventories`; `count` menor → `SplitAndPutStack`; `swap` → `MoveItemBetweenInventories` sobre o outro item. Sempre reler o slot depois (700 ms bastou no solo) e abortar se divergir.
- **Não testado:** `SplitAndPutStack` sobre pilha igual parcial (verificar no primeiro teste do MVP); convidado em co-op. A `domain/` não precisou mudar (nunca estoura `max_stack`).
- Sonda desativada no jogo (sem `enabled.txt`); UE4SS continua instalado. Próximo: Fase 2 (MVP com o freixo como Mordomo e atalho para Guardar).

### [2026-12-13] Fase 2: MVP do mod instalado

- **Arquivos:** `mod/ChestButler/Scripts/main.lua` (adaptador), `tests/mod.lua` (jogo simulado); `domain/network.lua` passou a incluir `item` nos movimentos. Testes: domain 20/20, mod 4/4.
- **Uso:** `Ctrl+F7` — o baú de freixo mais próximo (até 5 m, não privado) guarda nos baús comuns (freixo, carvalho, ferro, caixote) até 24 m. Misturar fixo ON; filtros ainda todos Padrão. Log em `ue4ss\Mods\ChestButler\butler.log`.
- **Proteções:** ignora privados (pessoal ou `bIsPrivatelyOwned`), trancados, fantasma/prévia (`bIsGhosted`/`bIsPreview`) e baú com item ilegível; um movimento por vez, conferindo antes e depois; para na primeira divergência.
- **Instalar:** copiar `Scripts/` e `domain/*.lua` para `ue4ss\Mods\ChestButler\Scripts\` + `enabled.txt`. Backup: `qa/save-backup-pre-mvp/`.
- **Pendente:** teste no jogo; dividir sobre pilha parcial; HUD, filtros, Extrator, Organizar, auto-guardar ao fechar, co-op.

### [2026-12-13] MVP validado no jogo

- Usuário confirmou. `qa/butler-mvp.log`: 5 movimentos para 2 baús, sobra 0. Save conferido: freixo esvaziado, carvalho 10→14 pilhas, caixote 9→10; totais por item idênticos ao backup (nada perdido nem duplicado).
- Ainda não exercitado no jogo: dividir sobre pilha parcial (nenhum item repetido no teste), solo apenas.
- **Próximo:** Fase 3 (HUD: botão Guardar, Misturar, filtros por baú, Extrator, Organizar).

### [2026-12-13] Fase 3 (parte 1): controles na janela do baú

- **Arquivos:** `mod/ChestButler/Scripts/ui.lua` (novo); `main.lua` (configuração salva, filtro por baú, `store(baú aberto)`); `tests/mod.lua`. Testes: domain 20/20, mod 7/7 (jogo simulado).
- **Janela:** `WBP_WorldActorInventory_MainPanel_C`; widgets adicionados ao `WidgetTree.RootWidget` (CanvasPanel), no topo central; baú aberto = `VerticalNavigation.CurrentInventory:GetOwner()`; cliques lidos de `CheckBox.IsChecked()` a cada 150 ms (`LoopInGameThreadWithDelay`).
- **Comportamento:** freixo aberto mostra Guardar + Misturar; todo baú permitido mostra os 4 filtros; privados não mostram nada. Salvos em `ue4ss\Mods\ChestButler\settings.txt` por `SpudGuid` (global entre mundos; só pt-BR).
- **Ainda não visto no jogo:** posição/legibilidade, se os cliques chegam, foco do teclado. Backup: `qa/save-backup-pre-ui/`. Faltam Extrator, Organizar, Enviar Tudo, banner, auto-guardar ao fechar, co-op.

### [2026-12-13] Controles sumiam logo após aparecer

- Sintoma: flash ao abrir o baú (controles no `RootWidget`, topo central). Log sem erro do mod; causa **não confirmada** (suspeita: cobertos/escondidos pela HUD).
- Mudança: controles agora dentro da coluna do baú (pai de `VerticalNavigation.LabelNameHorizontalBox`, `VerticalBox`); reinserção se forem removidos; inventário da API como reserva; `butler.log` registra mudanças de estado da janela (linhas `janela vis=...`). Testes 20/20 e 8/8; não visto no jogo.
- Há outro mod do usuário em `ue4ss\Mods\InfinityStamina` (menu F6); os erros `RootWidget`/`userdata` do `UE4SS.log` provavelmente são dele (não confirmado). Não mexer.

### [2026-12-13] Controles não apareciam na janela

- Causa (confirmada no `butler.log`): o pai de `LabelNameHorizontalBox` não é `VerticalBox` (a linha Nome/Vinculado/Privado é horizontal). Agora sobe os pais até um `VerticalBox`; reserva: `CanvasPanel` da janela ancorado logo abaixo dela (0.54, 0.47, medido no print 1920x1080). Testes 20/20 e 9/9; não visto no jogo. Arquivos copiados com o jogo aberto: valem a partir da próxima abertura.
- Crash às 15:34:29 (access violation em `UE4SS.dll`), 2 s após erro de uma versão antiga do mod `InfinityStamina`; **autor do crash não determinado**.
- **Atenção:** os mods carregam em qualquer mundo; o log mostrou o mundo `VIP-Buloque` ativo. Testar só no `Teste`.

### [2026-12-13] Controles piscavam ao fechar o baú

- Causa (`butler.log` 16:36): com a janela aberta, `VerticalNavigation.CurrentInventory` não dá um baú (`bau=nil`); ele só dá o freixo depois que a janela fecha, por isso o flash. A fonte certa deve ser `WorldInventoryManagerAPI.InventoryComponent` (válido só com a janela aberta) — **inferência, não vista no jogo**.
- Mudança: `ui.lua` usa só a API; se o dono não for um baú permitido, o log mostra `bau=recusado:<classe>`. `main.lua` confere a classe do ator antes de ler campos de baú. Testes 20/20 e 9/9 (`tests/mod.lua`, `ui.lua`, `main.lua`). Instalado com o jogo aberto: vale na próxima abertura.

### [2026-12-13] Baú aberto era recusado por estar trancado

- Log 16:44: a API entrega o baú certo (`bau=recusado:BP_BaseBuilding_Chest_Small_C`), mas o mod o recusava. Causa provável (**inferência**: a sonda viu `trancado=false` com o baú fechado): o jogo põe `LinkedInventoryComponent.bIsLocked` enquanto o baú está aberto. Isso também explica o flash ao fechar.
- Mudança: `chest_inventory(actor, open)` ignora a trava só para o baú da janela do jogador (também no botão Guardar); outros trancados seguem de fora; o log agora diz o motivo da recusa. Testes 20/20 e 10/10 (o mock novo reproduz a trava). Instalado com o jogo aberto; não visto no jogo.

### [2026-12-13] Revisão por 2 agentes da correção da trava

- Não refutaram o diagnóstico (`trancado` segue inferência). "Agora não aparece nada" veio de código antigo: o jogo carregou o mod às 16:45:19 e a correção foi gravada às 16:45:37.
- Pendente para co-op: `bIsLocked` é só um bool (não diz quem travou) e `execute()` não reconfere trava/privacidade entre movimentos. `BP_Components_WorldItemInventory` tem `CurrentActor`, `RequestLock`, `IsLockedByAnotherActor` (dump) — conferir no jogo antes de usar.

### [2026-12-13] Ajuste de fonte/quebra na UI e plano do Baú Mordomo dedicado

- **UI no jogo:** os controles apareceram na janela do baú (`butler.log` 16:50, print do usuário), mas com a fonte padrão do UMG (24 pt) estourando a borda direita.
- **Mudanças:** `mod/ChestButler/Scripts/ui.lua` agora busca a fonte nativa em `LabelNameHorizontalBox` / `LinkableOptionHorizontalBox` sem mutar o widget original, aplica `12` pt nos rótulos (`Guardar`, `Misturar`, filtros) e `10` pt no resumo com `SetAutoWrapText(true)`, além de padding mais compacto. `tests/mod.lua` atualizado com cenário de fonte/quebra.
- **Testes:** `tests/run.lua` 20/20, `tests/mod.lua` 11/11. `ui.lua` copiado para `ue4ss\Mods\ChestButler\Scripts\`. Ainda não validado visualmente no jogo após o ajuste.
- **Baú Mordomo dedicado (reaproveitando o modelo do baú de freixo):** confirmado em `CXXHeaderDump\Dominion.hpp` que `ABaseBuildingActor` expõe `BuildingPieceData` (`UBuildingPieceData*`) e `UE4SS_ObjectDump.txt` contém `BUILDPIECE_Chest_Small`. É possível clonar `BUILDPIECE_Chest_Small` via **RuneSchema** (`$Clone`, sem novo modelo 3D nem `.pak`) para criar uma peça construível própria (**Baú Mordomo**), diferenciando-a do baú de freixo comum para que os baús de freixo normais continuem como baús comuns da rede. Aguardando autorização do usuário para baixar/instalar o RuneSchema.

### [2026-12-13] RuneSchema v1.0.2 instalado e Baú Mordomo dedicado configurado

- **Backup de saves:** `qa/save-backup-pre-runeschema/`.
- **RuneSchema v1.0.2 (Steam):** baixado de `gh0sted5456-us/RuneSchema` (`RuneSchema-1.0.2-Manual-Steam.zip`, SHA-256 `EECEF9E53C0FFF64E60AAD56C5B1CB0F9F2D2C3FCDAE9DBDD1D3D2FF8420F812`), extraído em `ue4ss\Mods\RuneSchema\` e ativado em `ue4ss\Mods\mods.txt` (`RuneSchema : 1`).
- **Schema do Baú Mordomo:** criado `mod/ChestButler/RuneSchema/buildings/butler-chest.jsonc` (`BUILDPIECE_ChestButler` via `$Clone` de `BUILDPIECE_Chest_Small`, `Unlock: true`), copiado para `ue4ss\Mods\RuneSchema\mods\ChestButler\buildings\butler-chest.jsonc` e ativado em `ue4ss\Mods\RuneSchema\mods\runeschema.txt` (`ChestButler : 1`).
- **Detecção por peça:** `main.lua` agora identifica o Baú Mordomo por `actor.BuildingPieceData` (`BUILDPIECE_ChestButler`), mantendo o baú de freixo comum (`BUILDPIECE_Chest_Small`) como baú normal da rede e excluindo outros Mordomos dos alvos de depósito. `ui.lua` mostra `Guardar`/`Misturar` apenas no Baú Mordomo, filtros apenas nos baús comuns e registra `peca=<nome>` no `butler.log`.
- **Testes e deploy:** `tests/run.lua` 20/20, `tests/mod.lua` 12/12; `main.lua` e `ui.lua` copiados para `ue4ss\Mods\ChestButler\Scripts\`. **Ainda não testado no jogo** (carregamento do RuneSchema v1.0.2 na build 27268064, aparição de `Baú Mordomo` no menu de construção e nome exato retornado por `BuildingPieceData:GetFName()`).

### [2026-12-13] RuneSchema desativado; Baú Mordomo via toggle na janela do baú de freixo

- **Causa no RuneSchema v1.0.2:** `RuneSchema.log` mostrou `buildings loaded=1 errors=0`, mas 1 s depois o `DragonWildsBuildingModLoader` recusou o clone com `[BUILDING-ASSET][INVALID] ... clone lifetime was lost; registration refused` + `[RS-BLD-016]` (também havia `[RS-CFG-001] Invalid settings.ini line 188` do próprio pacote). `butler.log` confirmou `fonte nativa: 10.0` e que `peca=BUILDPIECE_Chest_Small` funcionava.
- **Decisão (aprovada pelo usuário):** RuneSchema desativado em `ue4ss\Mods\mods.txt` (`RuneSchema : 0`). Em vez de peça clonada, qualquer baú de freixo (`BP_BaseBuilding_Chest_Small_C`) tem a caixa **"Baú Mordomo"** na própria janela (`ui.lua`), salva em `settings.txt` como `<SpudGuid>=butler`. Marcado como Mordomo mostra `Guardar` + `Misturar`; desmarcado volta a ser baú comum com os 4 filtros.
- **Ajustes:** `LABEL_SIZE` ajustado de `12` para `11` pt (mais próximo da fonte nativa `10.0` vista no log).
- **Testes e deploy:** `tests/run.lua` 20/20, `tests/mod.lua` 13/13; `main.lua` e `ui.lua` copiados para `ue4ss\Mods\ChestButler\Scripts\`. **Ainda não testado no jogo** após esta alteração.

### [2026-12-13] RuneSchema removido; Extrator da Rede e Organizar Baús implementados

- **RuneSchema removido:** apagado `ue4ss\Mods\RuneSchema\` e removida a linha do `mods.txt` (ele ainda carregava por causa do `enabled.txt` interno).
- **Extrator da Rede e Organizar (`main.lua` + `ui.lua`):**
  - `main.lua`: adicionados `stock`, `pull`, `tidy`, suporte a `m.swap` no `execute()`, e leitura da mochila do jogador via `PlayerController.InventoryComponent` (confirmado em `Dominion.hpp` offset `0x1270`).
  - `ui.lua`: no Baú Mordomo, adicionados o botão **Organizar** e o painel **Extrator da Rede (`X livres`)** com campo de busca (`EditableTextBox`, sem acento via `domain/search.lua`), botão **Atualizar**, lista rolável (`SizeBox` + `ScrollBox`) e botões **`+1`** / **`+Pilha`** por item.
- **Testes e deploy:** `tests/run.lua` 20/20, `tests/mod.lua` 14/14; `main.lua` e `ui.lua` copiados para `ue4ss\Mods\ChestButler\Scripts\`. **Ainda não testado no jogo** (visibilidade/rolagem do `ScrollBox` e `EditableTextBox` dentro do painel do jogo, e `PlayerController.InventoryComponent` real ao extrair).

### [2026-12-13] Ícones, extração de quantidade X e visual em cards

- **Ícones e dados (`main.lua`):** `snapshot()` lê `data.Icon` (`TSoftObjectPtr<UTexture2D>`, confirmado em `Dominion.hpp`) e `stock()` repassa `icon` para a UI.
- **UI (`ui.lua`):**
  - Barra superior, filtros e Extrator envolvidos em `UBorder` escuro com linhas alternadas (`ROW_A`/`ROW_B`), título dourado e colunas alinhadas (`Fill` + `VAlign_Center`).
  - Cada item do Extrator exibe ícone `UImage` (`22x22` via `SetBrushFromSoftTexture`), nome/total e botões `+1`, `+X` (campo `Qtd:` editável, padrão `5`) e `+Pilha`.
- **Testes e deploy:** `tests/run.lua` 20/20, `tests/mod.lua` 14/14; `main.lua` e `ui.lua` copiados para `ue4ss\Mods\ChestButler\Scripts\`. **Ainda não testado no jogo** (`SetBrushFromSoftTexture`, `SetBrushColor` em `UBorder` e visual final do `EditableTextBox`).

### [2026-12-13] Busca escura, linhas 30px sem clipping, botões flat e atalhos de clique na linha

- **Tocha confirmada no print do usuário:** aparece como `Tocha (x1)` no Extrator (não sumiu; foi guardada em um dos baús próximos).
- **`main.lua`:** adicionado `input_state()` lendo `RightMouseButton` e `LeftShift`/`RightShift` via `PlayerController:IsInputKeyDown`/`WasInputKeyJustPressed`.
- **`ui.lua`:**
  - `Buscar item...` e `Qtd:` trocados de `EditableTextBox` (branco) para `UEditableText` dentro de `UBorder` escuro (`INPUT_BG`), herdando `ChestNameText.WidgetStyle`.
  - `Guardar`, `Organizar` e `Atualizar` agora usam `CheckBox` com `WidgetStyle.CheckBoxType = 1` (ToggleButton, sem caixinha) dentro de `UBorder` estilizado.
  - Lista do Extrator corrigida: `ScrollBox` envolve um `VerticalBox` (`list_vbox`) e cada item fica em um `SizeBox` com altura fixa `30` px, evitando sobreposição/clipping.
  - Removidos os botões `+1`/`+5`/`+Pilha` por linha; agora o clique direto na linha faz: Esquerdo = `1`, `Shift + Esquerdo` = `1 pilha`, Direito = abre barra inline para escolher quantidade `X`, `Shift + Direito` = `tudo` (`row.total`). Tick ajustado para `60 ms`.
- **Testes e deploy:** `tests/run.lua` 20/20, `tests/mod.lua` 14/14; `main.lua` e `ui.lua` copiados para `ue4ss\Mods\ChestButler\Scripts\`. **Ainda não testado no jogo** (resposta de `IsHovered()` / `IsInputKeyDown` com botão direito e visual final do `UEditableText` / `SizeBox` 30px).

### [2026-12-13] Removido brilho branco padrão dos botões e linhas clicáveis

- **Causa no print do usuário:** `CheckBoxType = 1` (ToggleButton) desenha os `FSlateBrush` padrão brancos do UE5 atrás do texto.
- **Mudança (`ui.lua`):** adicionado `make_flat_clickable(box)` que define `DrawAs = 0` (`ESlateBrushDrawType::NoDrawType`) em todos os brushes de `WidgetStyle` tanto nos botões (`Guardar`, `Organizar`, `Atualizar`, `Puxar`, `X`) quanto nas linhas da lista, mantendo os fundos escuros/dourados dos `UBorder`.
- **Testes e deploy:** `tests/run.lua` 20/20, `tests/mod.lua` 14/14; `ui.lua` copiado para `ue4ss\Mods\ChestButler\Scripts\`. **Ainda não testado no jogo** após esta correção.

### [2026-12-13] ScrollBox substituído por paginação fixa (6 itens/página)

- **Causa no print do usuário:** `UScrollBox` criado em runtime sobrepõe/empilha os filhos ao rolar dentro do painel nativo.
- **Mudança (`ui.lua`):** removido `UScrollBox` / `SizeBox` externo; agora `list_vbox` exibe até `PAGE_SIZE = 6` linhas de `30` px por página, com barra `< Anterior | Página X / Y (N itens) | Próxima >` quando houver mais de 1 página. A página atual é preservada ao puxar/atualizar e volta para a página 1 ao digitar na busca.
- **Testes e deploy:** `tests/run.lua` 20/20, `tests/mod.lua` 15/15; `ui.lua` copiado para `ue4ss\Mods\ChestButler\Scripts\`. **Ainda não testado no jogo** após esta alteração.

### [2026-12-13] Scroll virtualizado com roda do mouse e barra lateral dourada

- **Motivo:** `UScrollBox` criado em runtime buga a pintura no Slate ao rolar, mas o usuário queria rolagem contínua sem paginação.
- **Mudança (`main.lua` + `ui.lua`):**
  - `main.lua`: `input_state()` agora lê `MouseWheelAxis` (`GetInputAxisKeyValue`) e `MouseScrollUp`/`MouseScrollDown`.
  - `ui.lua`: janela fixa de `6` linhas (`VISIBLE_ROWS = 6`) em `VerticalBox` com barra de rolagem própria à direita (botões `^`/`v` + trilho escuro + indicador dourado proporcional) e rolagem pela roda do mouse quando o cursor está sobre o Extrator; tick ajustado para `25 ms`.
- **Testes e deploy:** `tests/run.lua` 20/20, `tests/mod.lua` 15/15; `main.lua` e `ui.lua` copiados para `ue4ss\Mods\ChestButler\Scripts\`. **Ainda não testado no jogo** (sensibilidade real de `MouseWheelAxis` / `IsHovered()` no tick de `25 ms`).

### [2026-12-13] Auto-guardar ao fechar, drag no scroll e visual vanilla

- **Mudanças (`main.lua` + `ui.lua`):**
  - `main.lua`: opção `auto_store` persistida em `settings.txt` (`auto_store=on/off`, padrão ON); `input_state()` agora lê também `LeftMouseButton` e `GetMousePosition` (`mouse_y`).
  - `ui.lua`: botões **Guardar** e **Organizar** agrupados lado a lado antes dos toggles (`Baú Mordomo`, `Misturar`, `Auto-guardar`); ao fechar a janela de um Baú Mordomo com `Auto-guardar` ligado, executa `mod.store` automaticamente; setas da barra atualizadas para `▲` / `▼` (`18x18` centralizadas) com arraste (`drag`) no trilho via `track_bg:IsHovered()` + `mouse_y`; cards, botões e linhas agora usam fundos translúcidos (`A = 0.14..0.35`) com borda fina dourada (`Background.DrawAs = 4`, `OutlineSettings`) para deixar a textura original do baú aparecer.
- **Testes e deploy:** `tests/run.lua` 20/20, `tests/mod.lua` 16/16; `main.lua` e `ui.lua` copiados para `ue4ss\Mods\ChestButler\Scripts\`. **Ainda não testado no jogo** (arraste com `GetMousePosition` no UE4SS, `OutlineSettings` nos `UBorder` e auto-guardar real ao fechar).

### [2026-12-13] Scrollbar com USlider nativo, bordas retas e feedback de hover/click

- **Mudanças (`main.lua` + `ui.lua`):**
  - `main.lua`: removido `GetMousePosition`/`LeftMouseButton` do `input_state()` (desnecessário com `USlider` nativo).
  - `ui.lua`:
    - Trilho customizado substituído por `USlider` vertical nativo (`orientation = 1`, `GetValue()`/`SetValue()`), permitindo arrastar e clicar em qualquer ponto da barra.
    - `OutlineSettings.RoundingType = 0` (`FixedRadius`) para corrigir a distorção oval vista nos botões `▲`/`▼` e na barra.
    - Feedback visual em tempo real: passar o mouse em uma linha escurece a linha (`ROW_HOVER`) e clicar dá um flash dourado (`ROW_CLICK`); botões também respondem ao hover (`BTN_HOVER` / `BTN_PRIMARY_HOVER`) e clique (`BTN_CLICK`).
- **Testes e deploy:** `tests/run.lua` 20/20, `tests/mod.lua` 16/16; `main.lua` e `ui.lua` copiados para `ue4ss\Mods\ChestButler\Scripts\`. **Ainda não testado no jogo** (visual do `USlider` vertical e `RoundingType = 0` no UE5).

### [2026-12-14] Toolchain UE 5.6.1 + RSDWCustomBuilds + retoc pronta e validada

- **UE 5.6.1:** instalada em `D:\UE\UE_5.6` (`++UE5+Release-5.6-CL-44394996`).
- **Ferramentas locais:** clonado `adamspiteri/RSDWCustomBuilds` (MIT) em `tools/RSDWCustomBuilds/`, baixado `retoc` v0.1.5 (`SHA-256` conferido: `CC036B06...63AA`) em `tools/retoc/` e configurado `tools/RSDWCustomBuilds/Tools/mod.config.ini`.
- **Smoke test UE 5.6.1:** executado via `Invoke-UnrealPython.ps1` (`UnrealEditor-Cmd.exe`) — `UnrealEditor-Dominion.dll` pré-compilado carregou com **0 erros** (`unreal.BuildingPieceData` e `unreal.RSDWEditorTools` disponíveis, `[ue-python] OK`), sem precisar instalar Visual Studio.
- **Próximo passo:** gerar e cozinhar `DA_ChestButler` (`PersistenceID = ChestButler_AshChest_v1`, apontando para `BP_BaseBuilding_Chest_Small_C`), empacotar em IoStore (`.pak`/`.utoc`/`.ucas`) e integrar o registro no catálogo em `mod/ChestButler/Scripts/`.

### [2026-12-14] DA_ChestButler gerado, cozido e empacotado em IoStore

- **Arquivos criados:**
  - `tools/T_Icon_ChestButler.png` (128x128 baú madeira/dourado).
  - `tools/ue_generate_butler_da.py` (gera `/Game/ChestButler/T_Icon_ChestButler` e `/Game/Gameplay/BaseBuilding_New/BuildingPieces/ChestButler/DA_ChestButler` com `PersistenceID = ChestButler_AshChest_v1` e `BuildableActor = BP_BaseBuilding_Chest_Small_C`).
  - `mod/ChestButler/Paks/RSDragonwilds-Z_ChestButler_P.{pak,utoc,ucas}` (copiado para `RSDragonwilds\Content\Paks\~mods\`).
- **Cook e empacotamento:** `RunUAT BuildCookRun -VersionCookedContent` passou com 0 erros (`2m 17s`); verificado que `DA_ChestButler.uasset` (1985 bytes) contém `PersistenceID` (serialização *tagged*); empacotado com `retoc to-zen` (`UE5_6`, `ucas` 25 232 bytes) sem incluir nenhum stub de editor.
- **`main.lua`:** `is_butler(actor)` agora reconhece automaticamente `DA_ChestButler` / `ChestButler_AshChest_v1` via `BuildingPieceData` (mantendo o fallback por `settings.txt` para baús de freixo já marcados) e registra `pak DA_ChestButler=<bool>` no `butler.log`.
- **Testes e deploy:** `tests/run.lua` 20/20, `tests/mod.lua` 17/17; `main.lua` copiado para `ue4ss\Mods\ChestButler\Scripts\`.
- **Pendente para aparecer no menu de construção:** o `.pak` contém `DA_ChestButler` e `T_Icon_ChestButler`, mas ainda **não** incluímos o patch de catálogo (`DA_BuildPieceCatalogue_Default` / `AssetRegistry.bin` ou registro via Lua na tabela de páginas), então o próximo passo após confirmar `pak DA_ChestButler=true` no `butler.log` é conectar `DA_ChestButler` na aba **Armazenamento** do menu de construção.

### [2026-12-14] piece.lua criado para carregar e registrar DA_ChestButler no catálogo

- **Diagnóstico do log (`butler.log` 08:44):** `pak DA_ChestButler=false` no boot porque `DA_ChestButler` precisa ser carregado explicitamente via `LoadAsset` / `AssetRegistryHelpers` (não é pré-carregado no startup antes do menu).
- **Mudança (`piece.lua` + `main.lua`):**
  - `mod/ChestButler/Scripts/piece.lua`: carrega `DA_ChestButler` (via `StaticFindObject` / `LoadAsset` / `AssetRegistryHelpers`), copia `DerivedData` de `BUILDPIECE_Chest_Small`, registra `PersistenceID = ChestButler_AshChest_v1` no `BuildingPieceSubsystem` e insere `DA_ChestButler` na coleção de `DA_BuildPieceCatalogue_Default` que contém `BUILDPIECE_Chest_Small` (aba **Armazenamento**), com retry a cada `1.5 s` até concluir.
  - `main.lua` passa a carregar `require("piece")({ log = log, valid = valid })`.
- **Testes e deploy:** `tests/run.lua` 20/20, `tests/mod.lua` 18/18; `main.lua` e `piece.lua` copiados para `ue4ss\Mods\ChestButler\Scripts\`. **Ainda não testado no jogo** após esta alteração.


### [2026-12-14] Catálogo binário na aba Armazenamento, remoção do toggle no freixo e filtros por proximidade

- **Diagnóstico:** `butler.log` (08:53) confirmou `pak DA_ChestButler carregado` e `subsistema: DA_ChestButler registrado`, mas a inserção em runtime em `DA_BuildPieceCatalogue_Default.Pages` via Lua não alterou o catálogo de construção.
- **Patch binário de catálogo (`tools/patch_butler_catalogue.py`):**
  - Extraído `DA_BuildPieceCatalogue_Default.{uasset,uexp}` do jogo (`1.1.0.2`, build `27268064`) via `retoc to-legacy`.
  - Inseridos `/Game/Gameplay/BaseBuilding_New/BuildingPieces/ChestButler/DA_ChestButler` e `DA_ChestButler` no NameMap (2331 -> 2333, com atualização de hashes, `ImportMap` e offsets do cabeçalho).
  - Adicionada a referência `SoftObject` no array da coleção de Armazenamento (`@2914`, 17 -> 18 itens, junto de `BUILDPIECE_Chest_Small`) e `ChestButler_AshChest_v1` em `AllPiecesInCatalogue` (`@28085`, 1144 -> 1145).
  - Reempacotado `mod/ChestButler/Paks/RSDragonwilds-Z_ChestButler_P.{pak,utoc,ucas}` (`retoc to-zen --version UE5_6`, verificado com `retoc list`) e copiado para `RSDragonwilds\Content\Paks\~mods\`.
- **Regras de baús (`main.lua`, `ui.lua`, `piece.lua`):**
  - `main.lua`: `is_butler(actor)` agora reconhece **apenas** `DA_ChestButler` / `ChestButler_AshChest_v1` (removido o fallback `settings.modes[key] == "butler"` e `is_ash`); `mode_of` trata eventuais entradas legadas `=butler` como `"default"`; adicionada `near_butler(actor)` verificando se há algum Baú Mordomo válido dentro de `RADIUS` (2400 = 24 m).
  - `ui.lua`: removida a caixa `"Baú Mordomo"` dos baús de freixo; baús comuns (incluindo freixo comum) exibem **apenas** os filtros quando `near_butler(actor)` for verdadeiro e ocultam toda a interface do mod quando estiverem fora do alcance de qualquer Baú Mordomo.
  - `piece.lua`: removida a tentativa de registro em runtime no catálogo (agora nativa via `.pak`), mantendo o carregamento de `DA_ChestButler` + `DerivedData` + registro no `BuildingPieceSubsystem`.
- **Testes e deploy:** `tests/run.lua` (**20/20**) e `tests/mod.lua` (**17/17**) passando; `main.lua`, `ui.lua` e `piece.lua` copiados para `ue4ss\Mods\ChestButler\Scripts\`.
- **Pendente / Riscos residuais:**
  - Ainda não testado in-game após esta alteração (se o ícone do `DA_ChestButler` aparecer na aba Armazenamento mas estiver bloqueado por progressão ou sem receita visível, pode ser necessário ajustar `AssetRegistry.bin` ou requisitos de craft).
  - Aproximação de `retoc to-legacy` isolado no `.utoc` do mod exige `global.utoc` do jogo (validado estruturalmente no `.uasset/.uexp` e via `retoc list`).


### [2026-12-14] Correção do crash ao selecionar DA_ChestButler na aba Armazenamento

- **Diagnóstico (`butler.log` 09:06–09:07 + comparação com `RSDWCustomBuilds`):**
  1. `piece.lua` rodava na tela inicial (`09:06:31`), quando `BUILDPIECE_Chest_Small` ainda não estava carregado (`StaticFindObject` retornava `nil`), deixando `DA_ChestButler` sem `DerivedData`, `BuildingStabilityProfileRowHandle`, `BuildXpEvent`, `BuildingPieceProxyData`, `Category`, `PieceTag` e `BuildableActor` válidos.
  2. `piece.lua` atribuía `da.BuildingPieceDataIndex = 651` (colidindo com peça vanilla e quebrando o probe de IoStore; conforme `RSDWCustomBuilds/Mod/Scripts/catalogue.lua`, DAs de mod devem manter `BuildingPieceDataIndex = -1`).
  3. `piece.lua` parava o loop após o registro na tela inicial (`sub_done = true`), não re-registrava ao entrar no mundo, não preenchia `PersistenceIDToBuildingPieceDataMap` nem `NumBuildingPieceDatas` (`1145` para índice `1144`), e não chamava `ProgressComponent:UnlockBuildings({ da })`.
- **Correção (`mod/ChestButler/Scripts/piece.lua` — somente Lua, sem reconstruir `.pak`):**
  - Carrega `BUILDPIECE_Chest_Small` via `LoadAsset` quando necessário e copia os 10 campos essenciais (`DerivedData`, `BuildingStabilityProfileRowHandle`, `BuildXpEvent`, `BuildingPieceProxyData`, `Category`, `PieceTag`, `BuildableActor`, `ShelterRequirementIcon`, `ShelterRequirementText`, `ConstructionXPOnBuild`).
  - Mantém `da.BuildingPieceDataIndex = -1`.
  - Mantém loop leve a cada `1500 ms` para detectar troca de `BuildingPieceSubsystem` / `PlayerController` (tela inicial -> mundo), preenchendo `PersistenceIDToDataMap`, `PersistenceIDToBuildingPieceDataMap`, `InternalNameToDataMap`, `BuildingPieceDataIndexToBuildingPieceData[1144]`, `NumBuildingPieceDatas = 1145`, e chamando `ProgressComponent:UnlockBuildings({ da })` uma vez por `ProgressComponent`.
- **Testes e deploy:** `tests/run.lua` (**20/20**) e `tests/mod.lua` (**17/17**) passando; `piece.lua` copiado para `ue4ss\Mods\ChestButler\Scripts\`.
- **Pendente / Riscos residuais:** ainda não testado ao vivo no jogo após a correção de `piece.lua`; caso o proxy/preview de construção no mundo ainda exija ajustes específicos do fluxo de colocação (como visto no `RSDWCustomBuilds`), será necessário inspecionar o `butler.log` gerado ao selecionar/posicionar.


### [2026-12-14] Registro nativo via AssetRegistry.bin filtrado (fix do crash em OnPieceSelected)

- **Causa raiz do segundo crash (`09:13`):** sem um `AssetRegistry.bin` pré-fabricado em uma pasta de plugin habilitado (`LoadPremadeAssetRegistry_Plugins`), o `AssetManager` do jogo não descobre `DA_ChestButler` no boot e o `BuildingPieceSubsystem` em C++ não preenche suas tabelas internas de `NetId` / índice — selecioná-lo no menu de construção dispara crash em `OnPieceSelected`.
- **Solução (`AssetRegistry.bin` + `piece.lua`):**
  - Exportado [AssetRegistry.bin](file:///d:/Projeto_mods/Dragon%20Wilds%20mods/Chest%20Butler/mod/ChestButler/Paks/AssetRegistry.bin) (1785 bytes) via UE 5.6.1 (`unreal_export_registry.py`) filtrado **apenas** para `/Game/ChestButler` e `/Game/Gameplay/BaseBuilding_New/BuildingPieces/ChestButler` (verificado que não contém stubs vanilla como `DT_StabilityProfile` ou `BP_BaseBuilding_Chest_Small`).
  - Implantado em `D:\SteamLibrary\steamapps\common\RSDragonwilds\RSDragonwilds\Plugins\Amd\FSR\AssetRegistry.bin`.
  - Atualizado [piece.lua](file:///d:/Projeto_mods/Dragon%20Wilds%20mods/Chest%20Butler/mod/ChestButler/Scripts/piece.lua) para **não** sobrescrever `da.BuildingPieceDataIndex` com `-1`, preservando o índice nativo atribuído pelo motor no boot.
- **Testes e deploy:** `tests/run.lua` (**20/20**) e `tests/mod.lua` (**17/17**) passando; `piece.lua` copiado para `ue4ss\Mods\ChestButler\Scripts\`.
- **Pendente / Riscos residuais:** ainda não testado ao vivo no jogo após implantar o `AssetRegistry.bin` e atualizar `piece.lua`.


### [2026-12-14] Ocultação de Nome/Vinculado/Privado no Mordomo, receita do Freixo, desbloqueio condicional e novo ícone

- **UI (`mod/ChestButler/Scripts/ui.lua`):**
  - Captura a linha nativa de opções (`LabelNameHorizontalBox.parent`, ou fallback para `LabelNameHorizontalBox`, `LinkableOptionHorizontalBox`, `PrivateOptionHorizontalBox`) e oculta (`COLLAPSED`) quando o baú aberto for o **Baú Mordomo**, restaurando (`VISIBLE`) em baús normais e ao fechar a janela.
- **Receita e desbloqueio (`mod/ChestButler/Scripts/piece.lua`):**
  - Copiados `Requirements` e `ReducedRefundedMaterials` de `BUILDPIECE_Chest_Small` para `DA_ChestButler`.
  - Definido `da.bIgnoreAutomaticUnlocks = true` e alterado `unlock_piece` para chamar `ProgressComponent:UnlockBuildings({ da })` **somente** quando `ProgressComponent:IsBuildingUnlocked(BUILDPIECE_Chest_Small)` for verdadeiro.
- **Ícone (`tools/make_butler_icon.py` + `tools/T_Icon_ChestButler.png`):**
  - Ícone antigo preservado em `tools/T_Icon_ChestButler_CurseForge.png`.
  - Novo ícone 256×256 gerado a partir do ícone vanilla do Baú de Freixo (`T_Icon_Storage_Chest_Sml_01v1.ubulk`, decodificado via header DDS DX10 BC7) com aura dourada e bigode clássico de mordomo na face frontal.
  - Reimportado em UE 5.6.1 (`tools/ue_generate_butler_da.py`), cozido (`RunUAT.bat` cook com 0 erros), reempacotado em `RSDragonwilds-Z_ChestButler_P.{pak,utoc,ucas}` (`338 183` bytes `.ucas`) e implantado em `RSDragonwilds\Content\Paks\~mods\`.
- **Testes e deploy:** `tests/run.lua` (**20/20**) e `tests/mod.lua` (**17/17**) passando; `ui.lua` e `piece.lua` implantados em `ue4ss\Mods\ChestButler\Scripts\`.
- **Pendente / Riscos residuais:** ainda não testado ao vivo no jogo após estas alterações (verificar visual do ícone na aba Armazenamento, ocultação da linha `Nome / Vinculado / Privado` e desbloqueio condicional junto ao Baú de Freixo).


### [2026-12-14] Ícone só com aura dourada, correção de bug no tidy() e endurecimento multiplayer

- **Ícone (`tools/make_butler_icon.py` + `tools/T_Icon_ChestButler.png`):**
  - Removido o bigode (`draw_mustache`), mantendo **apenas** a aura dourada ao redor do ícone do Baú de Freixo.
  - Reimportado em UE 5.6.1, cozido (`RunUAT.bat` com 0 erros) e reempacotado em `mod/ChestButler/Paks/RSDragonwilds-Z_ChestButler_P.{pak,utoc,ucas}`.
  - **Nota de deploy:** a cópia automática do `.ucas` para `Content\Paks\~mods\` foi bloqueada porque o jogo estava aberto no momento; os arquivos Lua (`main.lua`, `ui.lua`, `piece.lua`, `domain/network.lua`) foram copiados normalmente.
- **Bug corrigido (`domain/network.lua`):**
  - Em `arrange()`, o movimento de completar pilha parcial à frente de uma pilha cheia (`there.count ~= want.st.count`) não incluía `item = want.st.item`, o que causaria falha em `execute()` (`assert(item == m.item)`). Campo `item` adicionado e coberto por teste em `tests/run.lua`.
- **Multiplayer (`mod/ChestButler/Scripts/main.lua` + `piece.lua`):**
  - Adicionado `local_player_controller()` em `main.lua` filtrando `FindAllOf("PlayerController")` por `IsLocalPlayerController() == true` (com fallback para `FindFirstOf`), usado em `player()`, `input_state()` e `piece.lua:unlock_piece()` — evita atuar sobre o `PlayerController` de outro jogador no multiplayer.
  - Protegido `chest_key(actor)` com `pcall` em `actor.SpudGuid` caso um cliente multiplayer leia um baú recém-replicado antes da replicação do `SpudGuid`.
  - Definido `da.bOnlyAvailableToHost = false` em `piece.lua:sync_from_ash()` para clientes multiplayer poderem construir o `DA_ChestButler`.
  - **Requisito multiplayer:** Host e todos os Clientes precisam ter o mod (`.pak/.utoc/.ucas` + `AssetRegistry.bin` + scripts UE4SS) instalados; filtros por baú (`settings.txt`) ficam salvos localmente em cada jogador.
- **Testes:** `tests/run.lua` (**20/20** + caso de pilha parcial no `tidy`) e `tests/mod.lua` (**18/18**, incluindo cenário multiplayer com `RemotePC` + `LocalPC`) passando.
- **Pendente / Riscos residuais:**
  - Falta fechar o jogo e copiar `mod/ChestButler/Paks/RSDragonwilds-Z_ChestButler_P.*` para `Content\Paks\~mods\` para ver o ícone sem bigode in-game.
  - Ainda não testado em uma sessão multiplayer real com 2 jogadores (especialmente replicação de `MoveItemBetweenInventories` / `SplitAndPutStack` e `SpudGuid` no cliente).


### [2026-12-14] Fix de clique direito, ícones nativos na legenda, "Enviar Tudo" + "Barra Rápida" e deploy do .pak

- **Clique Direito e Shift+Clique Direito (`main.lua` + `ui.lua`):**
  - Adicionados `RegisterKeyBind(Key.RIGHT_MOUSE_BUTTON, ...)` e `RegisterKeyBind(Key.RIGHT_MOUSE_BUTTON, { ModifierKey.SHIFT }, ...)` em `main.lua`, sinalizando `os_rmb` / `os_shift` para `input_state()` e `ui.lua` (`rmb_click = os_rmb or (rmb and not view.rmb_was_down)`), eliminando a perda de cliques rápidos entre ticks de `25 ms`.
- **Legenda com ícones nativos (`ui.lua`):**
  - Substituída a linha de texto por `HorizontalBox` usando as texturas nativas do jogo (`T_Mouse-Buttons-Left`, `T_Mouse-Buttons-Right`, `T_Keys-Special-Shift`) via `SetBrushFromTexture` (com fallback em texto caso alguma textura não esteja carregada).
- **Botão `"Enviar Tudo"` e opção `"Barra Rápida"` (`main.lua` + `ui.lua`):**
  - `main.lua`: `snapshot` aceita intervalo `[first_slot, last_slot]`; `send_all` separa `bag` (`NumberOfQuickActionSlots .. MaxSlotCount - 1`) e `hotbar` (`0 .. NumberOfQuickActionSlots - 1`) e chama `net.send_all(bag, hotbar, deposit, settings.include_hotbar, ...)`. `include_hotbar` é persistido em `settings.txt` (padrão `off`).
  - `ui.lua`: adicionados botão `"Enviar Tudo"` (ao lado de `"Guardar"` e `"Organizar"`) e checkbox `"Barra Rápida"` (na linha de opções junto de `"Misturar"` e `"Auto-guardar"`).
- **Testes e deploy completo:**
  - `tests/run.lua` (**20/20**) e `tests/mod.lua` (**19/19**) passando.
  - `main.lua` e `ui.lua` copiados para `ue4ss\Mods\ChestButler\Scripts\`, e `RSDragonwilds-Z_ChestButler_P.{pak,utoc,ucas}` (ícone só com aura, sem bigode) copiado com sucesso (`PAK_DEPLOYED_OK`) para `Content\Paks\~mods\`.
- **Pendente / Riscos residuais:** ainda não testado ao vivo no jogo após estas alterações (verificar responsividade do `Key.RIGHT_MOUSE_BUTTON` no menu de baú, alinhamento dos ícones de entrada e separação real dos slots da Barra Rápida via `NumberOfQuickActionSlots`).


### [2026-12-14] Tutorial no rodapé, proporção nativa dos ícones e botão "Pegar Tudo"

- **UI (`mod/ChestButler/Scripts/ui.lua`):**
  - Movida a barra de legenda (`v.hint_row`) para o rodapé nativo `panel.InventoryInputs` (pai de `InputsTakeAll`), ocultando `InputsTakeAll`, `InputsFillStacks`, `InputsSort` e `InputsSort_Gamepad` apenas no Baú Mordomo e restaurando-os nos baús comuns e ao fechar a janela (com fallback para `ext_box` se `InventoryInputs` não existir).
  - `hint_icon()` agora lê `tex:Blueprint_GetSizeX()` e `tex:Blueprint_GetSizeY()` para calcular a largura proporcional à altura (`20 px`), eliminando a distorção/achatamento do ícone `Shift` (`T_Keys-Special-Shift`).
  - Renomeado o botão `"Enviar Tudo"` para `"Pegar Tudo"`.
- **Testes e deploy:** `tests/run.lua` (**20/20**) e `tests/mod.lua` (**19/19**) passando; `ui.lua` copiado para `ue4ss\Mods\ChestButler\Scripts\`.
- **Pendente / Riscos residuais:** ainda não testado ao vivo no jogo após estas alterações (verificar alinhamento do `hint_row` dentro do rodapé de `InventoryInputs` e proporção real do ícone `Shift` em tela).


### [2026-12-14] Remoção do botão "Organizar" e ajuste visual do rodapé no estilo vanilla

- **UI (`mod/ChestButler/Scripts/ui.lua`):**
  - Removido o botão `"Organizar"` da barra de ações do Baú Mordomo (mantendo apenas `"Guardar"` e `"Pegar Tudo"`).
  - Ajustada a legenda do rodapé (`v.hint_row`) para seguir o estilo vanilla: sem separadores `|`, rótulo antes do ícone (`Puxar 1 [LMB]   Pilha [SHIFT]+[LMB]   Qtd [RMB]   Tudo [SHIFT]+[RMB]`), fonte `12 pt` branca com sombra escura (`SetShadowOffset` / `SetShadowColorAndOpacity`) e ícone `Shift` em `38×26 px` (sem achatamento).
- **Testes e deploy:** `tests/run.lua` (**20/20**) e `tests/mod.lua` (**19/19**) passando; `ui.lua` implantado em `ue4ss\Mods\ChestButler\Scripts\`.
- **Pendente / Riscos residuais:** ainda não testado ao vivo no jogo após estes ajustes visuais no rodapé.


### [2026-12-14] Restauração do "Organizar", ocultação de "Organizar (peso) [V]" e SizeBox no Shift

- **UI (`mod/ChestButler/Scripts/ui.lua`):**
  - Restaurado o botão `"Organizar"` (`v.tidy`) na barra de ações do Baú Mordomo (`Guardar`, `Organizar`, `Pegar Tudo`).
  - Ocultado `InputLegendInventory.SortInputLabel` (`Organizar (peso) [V]` acima de `Fechar [ESC]`) enquanto o Baú Mordomo está aberto, restaurando-o nos baús comuns e ao fechar a janela.
  - Envolvido cada ícone de `hint_icon()` em um `USizeBox` explícito (`44×24 px` para `Shift`, `24×24 px` para mouse) para impedir que o layout do UMG achate o ícone do `Shift`.
- **Testes e deploy:** `tests/run.lua` (**20/20**) e `tests/mod.lua` (**19/19**) passando; `ui.lua` implantado em `ue4ss\Mods\ChestButler\Scripts\`.
- **Pendente / Riscos residuais:** ainda não testado ao vivo no jogo após estas alterações (verificar se `InputLegendInventory.SortInputLabel` é o widget do canto inferior direito em runtime e se `44×24 px` no `USizeBox` deixa o `Shift` sem achatamento).


### [2026-12-14] Mantido "Organizar (tipo) [V]" do inventário do jogador

- **UI (`mod/ChestButler/Scripts/ui.lua`):**
  - Removida a tentativa de ocultar `InputLegendInventory.SortInputLabel`, mantendo o `"Organizar (tipo) [V]"` da mochila do jogador no canto inferior direito.
- **Testes e deploy:** `tests/run.lua` (**20/20**) e `tests/mod.lua` (**19/19**) passando; `ui.lua` implantado em `ue4ss\Mods\ChestButler\Scripts\`.
- **Pendente / Riscos residuais:** esta versão exata sem o loop de `SortInputLabel` não foi re-aberta no jogo, mas apenas remove código que não afetava o fluxo principal.


### [2026-12-14] Repositório GitHub público, ícone, screenshots e Release v1.0.0

- **Documentação e mídia:**
  - Criados `.gitignore`, `LICENSE` (MIT) e `README.md` com instruções de instalação, funcionalidades, requisitos de multiplayer e testes.
  - Gerado ícone do mod em `assets/icon.png` e adicionadas screenshots reais in-game em `docs/screenshots/butler-ui.jpg` e `docs/screenshots/extractor-list.jpg`.
- **Empacotamento e Release:**
  - Executados `tests/run.lua` (**20/20**) e `tests/mod.lua` (**19/19**).
  - Gerado pacote de distribuição `dist/ChestButler-v1.0.0.zip` contendo `RSDragonwilds/Binaries/Win64/ue4ss/Mods/ChestButler/`, `RSDragonwilds/Content/Paks/~mods/RSDragonwilds-Z_ChestButler_P.{pak,utoc,ucas}`, `RSDragonwilds/Plugins/Amd/FSR/AssetRegistry.bin`, `README.md` e `LICENSE`.
  - Publicado repositório público `Buloque/ChestButlerDragonwilds` no GitHub com tag e Release `v1.0.0`.


### [2026-12-14] Detecção automática de idioma e suporte a 12 línguas (`i18n.lua`)

- **Novo módulo (`mod/ChestButler/Scripts/i18n.lua`):**
  - Detecção automática via `UKismetInternationalizationLibrary:GetCurrentLanguage()` (com fallback para `GetCurrentCulture()`, override opcional `lang=<code>` em `settings.txt`, e fallback seguro para `en`).
  - Tradução completa de todos os textos da UI e da peça construível em **12 idiomas**: `en`, `pt`, `es`, `fr`, `de`, `it`, `pl`, `ru`, `ja`, `ko`, `zh-Hans`, `zh-Hant`.
- **Integração (`main.lua`, `piece.lua`, `ui.lua`):**
  - `main.lua`: carrega `i18n`, lê/preserva `lang=` opcional no `settings.txt` e fornece `tr` / `lang` para `piece.lua` e `ui.lua`.
  - `piece.lua`: atualiza `DisplayName` e `Description` de `DA_ChestButler` em runtime quando o idioma muda.
  - `ui.lua`: substitui todos os textos fixos por `tr(...)` e atualiza os rótulos via `apply_lang()` ao abrir o baú se o idioma do jogo tiver mudado.
- **Testes e deploy:** `tests/run.lua` (**20/20**) e `tests/mod.lua` (**20/20**, validando todas as chaves nos 12 idiomas, normalização e troca dinâmica para `en-US`) passando; `i18n.lua`, `main.lua`, `ui.lua` e `piece.lua` copiados para `ue4ss\Mods\ChestButler\Scripts\`.
- **Pendente / Riscos residuais:** ainda não testado ao vivo no jogo trocando o idioma nas configurações; também vale atualizar o `dist/ChestButler-v1.0.0.zip` e o repositório GitHub quando for lançar a próxima release (ex.: `v1.1.0`).


### [2026-12-14] Release v1.1.0 publicada no GitHub

- Atualizado `README.md` com suporte automático a 12 idiomas e `tests/mod.lua` (`20/20`).
- Gerado `dist/ChestButler-v1.1.0.zip` com `i18n.lua` e scripts atualizados, enviado commit para `main` e publicada a Release `v1.1.0` no GitHub (`Buloque/ChestButlerDragonwilds`).


### [2026-12-14] Correção de extensões para CurseForge (`RSDragonwilds-Z_ChestButler_Registry_P.pak`)

- **Motivo:** CurseForge rejeitou `v1.0.0` por conter `.bin` (`AssetRegistry.bin`) e `.md` (`README.md`), aceitando apenas `.txt`, `.lua`, `.dll`, `.pak`, `.utoc`, `.ucas`.
- **Solução:**
  - Empacotado `mod/ChestButler/Paks/AssetRegistry.bin` dentro de `mod/ChestButler/Paks/RSDragonwilds-Z_ChestButler_Registry_P.pak` via `UnrealPak.exe` (mount point `../../../RSDragonwilds/Plugins/Amd/FSR/`), implantado em `Content\Paks\~mods\` e removido o `AssetRegistry.bin` solto de `Plugins\Amd\FSR\`.
  - Reconstruído `dist/ChestButler-v1.1.0.zip` com `README.txt` e `LICENSE.txt` (sem `.bin`, sem `.md` e sem arquivo sem extensão), validado com assert estrito de extensões permitidas, e atualizado na Release `v1.1.0` no GitHub.


### [2026-12-14] AssetRegistry.bin embutido em RSDragonwilds-Z_ChestButler_P.pak

- Removido `RSDragonwilds-Z_ChestButler_Registry_P.pak` (sem `.utoc` correspondente, o UE 5.6 falhava com `IoStore container ...Registry_P.utoc not found`).
- Embutido `AssetRegistry.bin` diretamente no `RSDragonwilds-Z_ChestButler_P.pak` (`2285` bytes, mount point `../../../RSDragonwilds/Plugins/Amd/FSR/`), mantendo o trio `RSDragonwilds-Z_ChestButler_P.{pak,utoc,ucas}` em `Content\Paks\~mods\`.
- Reconstruído `dist/ChestButler-v1.1.0.zip` (100% extensões permitidas pelo CurseForge) e atualizada a Release `v1.1.0` no GitHub.


### [2026-12-14] Movimentos instantâneos, área clicável total nos botões e fix de sobreposição no rodapé

- **`mod/ChestButler/Scripts/main.lua`:**
  - `execute()` agora itera em loop `while` e verifica `is_applied()` imediatamente após cada `MoveItemBetweenInventories` / `SplitAndPutStack`, avançando em `0 ms` no solo/host e recorrendo a polling assíncrono (`30 ms`, até 60 tentativas) apenas quando a replicação remota ainda não aplicou.
- **`mod/ChestButler/Scripts/ui.lua`:**
  - `button()` agora aplica padding em um `UBorder` transparente *dentro* do `UCheckBox` (e `0` na borda externa), tornando 100% da área do botão clicável.
  - `tick()` garante que `vanilla_inputs` (`Pegar Tudo [R] / Preencher pilhas [F] / Organizar [SPACE]`) e `vanilla_options` (`Nome / Vinculado / Privado`) permaneçam `COLLAPSED` enquanto o Baú Mordomo estiver aberto mesmo se o jogo tentar reexibi-los.
- **Testes, deploy e Release:** `tests/run.lua` (**20/20**) e `tests/mod.lua` (**20/20**) passando; scripts implantados em `ue4ss\Mods\ChestButler\Scripts\`, `dist/ChestButler-v1.1.0.zip` reconstruído e atualizado na Release `v1.1.0` do GitHub.
