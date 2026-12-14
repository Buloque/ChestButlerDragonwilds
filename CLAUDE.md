# CLAUDE.md — ChestButler (RuneScape: Dragonwilds)

Você está trabalhando no mod **ChestButler** para **RuneScape: Dragonwilds** (inspirado em https://github.com/EladKarni/ChestButler).

## Ordem Obrigatória ao Iniciar Qualquer Sessão

1. Leia [AGENT_INSTRUCTIONS.md](AGENT_INSTRUCTIONS.md) (especificação funcional completa e arquitetura).
2. Leia [MEMORY.md](MEMORY.md) (estado atual do projeto, APIs reais já mapeadas e histórico de alterações).
3. Siga estritamente [.agent/rules/ponytail.md](.agent/rules/ponytail.md) (*Ponytail / lazy senior dev / YAGNI*):
   - Menor diff funcional possível, zero abstrações especulativas, zero dependências desnecessárias e nada fora do escopo pedido.
   - Sempre encerre suas respostas em 1–2 linhas indicando **o que não foi verificado/testado diretamente** e **quaisquer riscos residuais**.

## Stack Oficial e Proibição de Alucinar APIs

- **Nunca invente classes, UFunctions, eventos, widgets ou campos JSON do jogo.** Confirme tudo nos arquivos reais da máquina ou nos pacotes oficiais das ferramentas abaixo antes de escrever código:
  - **RE-UE4SS** (`https://github.com/UE4SS-RE/RE-UE4SS`): runtime Lua/C++, hooks, Live View e dumps reais (`CXXHeaderDump` / Lua types) dos `Actor`s e containers de baús/inventário.
  - **RuneSchema** (`https://www.curseforge.com/runescape-dragonwilds/ue4ss-mods/runeschema` + *RuneSchema Doctor*): priorize registrar o Baú Mordomo, plano de construção, metadados e receita de crafting via JSON em runtime (evitando exigir instalação da Unreal Engine 5 completa para cozinhar `.pak` sempre que possível).
  - **RSDWTools** (`https://rsdwtools.com/` + *RSDW Dev Kit*): referência de IDs reais de itens/receitas (para categorizar ferramentas, poções, comidas, armas, armaduras e minérios no filtro `Só Mesmo Tipo`) e manipulação rápida de saves em `%localappdata%\RSDragonwilds\Saved\` para QA.

## Addons e Economia de Contexto

- **Graphify** ([.agents/skills/graphify/SKILL.md](.agents/skills/graphify/SKILL.md)): assim que houver código no repositório, mantenha `graphify-out/` atualizado (`/graphify .`) e consulte o grafo antes de varrer arquivos manualmente.
- **Context Mode** ([.vscode/mcp.json](.vscode/mcp.json)): nunca despeje dumps gigantes do UE4SS, `.pak` ou logs inteiros na janela de contexto — filtre apenas os símbolos e linhas relevantes.
- **RTK (`rtk`)**: mantenha saídas de comandos, builds e testes enxutas (`rtk gain` para acompanhar a economia).

## Arquitetura, Testes e Memória Persistente

- **Domínio isolado (`domain/`):** toda a lógica pura da rede de baús (prioridades do `Guardar`, `Misturar: ON/OFF`, `Enviar Tudo` + `Barra Rápida: OFF/ON`, contador `(X livres)`, busca multi-palavras sem acentos, `Extrator`, `Organizar Baús` e os 4 filtros `Padrão`, `Só Mesmo Tipo`, `Itens do Baú` e `Bloqueado`) deve ficar desacoplada da engine e possuir **testes unitários automatizados passando 100%** antes de testar no jogo.
- **Atualização obrigatória do [MEMORY.md](MEMORY.md):** ao concluir qualquer descoberta técnica, criação/edição de arquivo, correção de bug ou execução de testes, registre uma entrada concisa em [MEMORY.md](MEMORY.md) com o que mudou, por quê, arquivos tocados e status dos testes.
