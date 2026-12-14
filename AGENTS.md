# Regras do Projeto — ChestButler (RuneScape: Dragonwilds)

Antes de iniciar qualquer tarefa neste repositório:

1. **Leia o guia completo do projeto:** [AGENT_INSTRUCTIONS.md](AGENT_INSTRUCTIONS.md) e o histórico atual em [MEMORY.md](MEMORY.md).
2. **Siga estritamente as regras de simplicidade (Ponytail / YAGNI):** [.agent/rules/ponytail.md](.agent/rules/ponytail.md). Não crie abstrações desnecessárias, dependências extras ou funcionalidades fora do escopo pedido. Sempre termine suas respostas apontando o que não foi verificado/testado diretamente e os riscos residuais.
3. **Nunca invente APIs do RuneScape: Dragonwilds — use a stack oficial do ecossistema:**
   - **RE-UE4SS (`https://github.com/UE4SS-RE/RE-UE4SS`):** Base de runtime (Lua/C++), Live View e dump real de `UObject`/`UFunction`/headers do jogo.
   - **RuneSchema (`https://www.curseforge.com/runescape-dragonwilds/ue4ss-mods/runeschema`):** Priorize o RuneSchema (e *RuneSchema Doctor* para validação) para definir o item/plano de construção do Baú Mordomo, receitas de crafting e metadados via JSON em runtime, evitando instalar a Unreal Engine 5 completa para cozinhar `.pak` sempre que o RuneSchema cobrir o caso.
   - **RSDWTools (`https://rsdwtools.com/` + *RSDW Dev Kit*):** Referência para IDs reais de itens/receitas, taxonomia de categorias, estrutura de saves (`%localappdata%\RSDragonwilds\Saved\`) e preparo rápido de saves de teste (QA).
   - Sempre confirme classes, eventos, schemas JSON e widgets nos arquivos reais antes de escrever código.
4. **Use os addons configurados:**
   - **Graphify (`.agents/skills/graphify/SKILL.md`):** Use `/graphify .` e consultas ao grafo assim que o código existir no projeto.
   - **Context Mode (`.vscode/mcp.json`):** Evite despejar saídas gigantes de dumps da Unreal Engine, listas inteiras de assets/classes ou logs brutos no contexto.
   - **RTK (`rtk`):** Mantenha saídas de terminal, build e testes enxutas (`rtk gain` para acompanhar a economia).
5. **Testes obrigatórios:** Toda a lógica pura da rede de baús (`domain/` — distribuição, mistura, filtros, busca sem acentos, extração e organização) deve ficar desacoplada da engine e ter testes unitários automatizados passando 100% antes de validar in-game.
6. **Memória persistente obrigatória (`MEMORY.md`):** Crie e atualize **sempre** o arquivo [MEMORY.md](MEMORY.md) a cada etapa ou alteração realizada, registrando data/hora, decisões de arquitetura, APIs/hooks reais descobertos no jogo, arquivos criados/alterados, testes executados e pendências/riscos. Nunca encerre uma alteração de código sem atualizar [MEMORY.md](MEMORY.md).
