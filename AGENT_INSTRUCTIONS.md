# Especificação Completa e Guia Técnico — ChestButler (RuneScape: Dragonwilds)

Mod de gerenciamento e organização inteligente de baús para **RuneScape: Dragonwilds**, replicando o comportamento completo do **ChestButler** (inspirado originalmente em https://github.com/EladKarni/ChestButler).

---

## 1. Stack Oficial, Fluxo Obrigatório de Trabalho e Memória

1. **Ferramentas e Frameworks de Base (Prioridade Alta):**
   - **RE-UE4SS** (`https://github.com/UE4SS-RE/RE-UE4SS`): motor de hooks, scripts Lua/C++ em runtime e geração de dumps (`CXXHeaderDump` / `Lua` types / Live View) para inspecionar os `Actor`s e componentes reais de baús, inventários e UI do jogo.
   - **RuneSchema** (`https://www.curseforge.com/runescape-dragonwilds/ue4ss-mods/runeschema`): framework baseado em JSON sobre UE4SS para registrar novos conteúdos, planos de construção (o próprio Baú Mordomo colocável na base) e receitas de crafting em runtime sem exigir "cooking" pesado na Unreal Engine 5. Use também o *RuneSchema Doctor* para validar schemas e setup.
   - **RSDWTools** (`https://rsdwtools.com/` e *RSDW Dev Kit*): referência prática para mapear IDs reais de itens/receitas (essencial para categorizar ferramentas, poções, comidas, armas, armaduras e minérios no filtro `Só Mesmo Tipo`), estrutura de saves em `%localappdata%\RSDragonwilds\Saved\` e geração rápida de inventários de teste.
2. **Inspeção antes de implementação:** Verifique a instalação local de *RuneScape: Dragonwilds*, a documentação/schemas reais do *RuneSchema* e os dumps do *RE-UE4SS*. Nunca assuma nomes de classes, UFunctions, chaves JSON do RuneSchema ou widgets sem confirmar nos arquivos reais.
3. **Arquitetura desacoplada (`domain/` vs `engine/`):**
   - `domain/`: regras puras de ordenação, mistura, filtros, contagem de slots livres, busca multi-palavras sem acento, extração (`pull`) e organização (`tidy`), 100% cobertas por testes automatizados (ex.: suíte Lua/Busted ou C++ independente da engine).
   - Integração com o jogo: schemas JSON do *RuneSchema* + adaptadores finos via *RE-UE4SS* sobre os containers/baús reais, persistência e UI.
4. **Registro contínuo em [MEMORY.md](MEMORY.md):**
   - Ao concluir qualquer descoberta técnica, criação de arquivo, ajuste de UI, correção de bug ou build, adicione uma entrada cronológica enxuta em [MEMORY.md](MEMORY.md) listando **o que mudou**, **por que mudou**, **arquivos tocados** e **status dos testes**.

---

## 2. Objeto Principal: Baú Mordomo (Butler Chest)

- Um baú craftável que atua como central da base e detecta automaticamente todos os baús comuns num **raio configurável (ex.: 24 metros / equivalente a 24 blocos)**, sem cabos ou tubos.
- Suporte a versão simples (18 slots) e grande/dupla (36 slots), se o sistema de construção do jogo comportar variações, preservando animações e sons 3D nativos de abrir/fechar.
- **Multiplayer-safe:** sincronização em tempo real se múltiplos jogadores abrirem o baú simultaneamente; só fecha a tampa e executa o auto-guardar ao fechar quando o último jogador sair da interface.

---

## 3. Interface Unificada (HUD do Baú Mordomo)

### Coluna Esquerda — Depósito + Inventário do Jogador

1. **Janela "Baú Mordomo — Depósito":**
   - Grade de slots de depósito temporário.
   - Botão **"Guardar"** (também executa automaticamente ao fechar quando o último jogador fecha a janela).
   - Botão booleano **"Misturar: ON / OFF"** (inicia **ON** por padrão, persistido no mundo e compartilhado entre todos os jogadores):
     - **Ordem de prioridade ao guardar (`sortFrom`):**
       1. Baús desbloqueados (`!= BLOCKED`) que já contenham exatamente o mesmo item (completa pilhas existentes primeiro).
       2. Baús com filtro **"Só Mesmo Tipo"** (`STRICT_TYPE`) que já contenham itens da mesma categoria.
       3. Baús no modo **Padrão** (`SAME_CATEGORY`) que já contenham itens da mesma categoria.
       4. Baús no modo **Padrão** completamente vazios.
       5. *(Somente se `Misturar: ON`)* Preenche qualquer baú no modo **Padrão** com slots livres até lotar antes de passar ao próximo — **sem nunca invadir baús filtrados (`Só Mesmo Tipo` / `Itens do Baú`) nem `Bloqueados`**.
     - Qualquer excedente que não couber permanece intacto no depósito do Baú Mordomo.

2. **Janela "Seu Inventário" (Mochila + Barra Rápida / Hotbar):**
   - Botão **"Enviar Tudo"** no canto superior direito: envia os itens do inventário do jogador até o depósito, respeitando estritamente o limite de capacidade do depósito.
   - Botão booleano **"Barra Rápida: OFF / ON"** ao lado de *Enviar Tudo* (inicia **OFF** por padrão para proteger armas e ferramentas equipadas; quando **ON**, *Enviar Tudo* inclui também a barra rápida).
   - **Atalhos de mouse nos slots (entre Inventário e Depósito):**
     - Clique esquerdo: transfere a pilha inteira.
     - Clique direito: transfere 1 unidade.
     - Duplo clique: transfere todas as pilhas iguais daquele item.
     - `Shift + Segurar Clique Esquerdo + Arrastar sobre os slots` (sweep): transfere rapidamente os itens por onde o cursor passar.

### Coluna Direita — Extrator da Rede + Filtros dos Baús

1. **Cabeçalho e Aviso Persistente:**
   - Título **"Extrator da Rede"** acompanhado do contador em tempo real **`(X livres)`** — soma apenas os slots vazios dos baús no modo **Padrão**, garantindo que `>= 1 livres` com `Misturar: ON` sempre signifique espaço real disponível para guardar.
   - Botão para alternar entre **"Extrator"** e **"Filtrar Baús"**, mais botão **`?`** com tooltip explicando o atalho de filtrar mirando direto no baú.
   - **Banner de Aviso Persistente (sem mensagens no chat in-game):** quando faltar espaço nos baús próximos, exibir o aviso apenas no banner da UI do baú. Esse aviso deve **persistir mesmo fechando e reabrindo o baú e ser compartilhado entre todos os jogadores** até aumentar o número de slots livres na rede ou todos os itens pendentes serem guardados com sucesso.

2. **Aba "Extrator da Rede":**
   - Busca **multi-palavras e insensível a acentos e maiúsculas/minúsculas** (ex.: `"minerio ferro"` encontra `"Minério de Ferro"`).
   - Lista agregada de todos os itens nos baús próximos (excluindo `Bloqueados`), exibindo ícone, nome localizado, total somado (`xN`) e botões para puxar **`1`** ou **`Pilha (Stack)`** para o inventário do jogador.
   - Botão **"Organizar Baús" (Tidy):** consolida pilhas parciais, envia itens correspondentes para baús dedicados (`Itens do Baú` e `Só Mesmo Tipo`) e reorganiza os baús `Padrão` agrupando itens iguais e da mesma categoria juntos.

3. **Filtros Individuais por Baú Comum (Aba "Filtrar Baús" + Atalho `Agachar/Shift + Interagir` mirando no baú):**
   - Persistido por baú no save do mundo, com 4 modos (destaque visual limpo no botão ativo, sem glifos Unicode não suportados e sem prefixo `[ATIVO]` redundante, acompanhado de um resumo explicativo do modo selecionado):
     1. **Padrão (Tipo / Mistura):** agrupa por categoria ou aceita mistura quando `Misturar: ON` estiver ligado.
     2. **Filtro: Só Mesmo Tipo (`STRICT_TYPE`):** aceita exclusivamente itens da mesma categoria dos que já estão dentro daquele baú (ex.: Ferramentas com Ferramentas como machados/picaretas, Poções com Poções, Comidas com Comidas, Armas, Armaduras, Minérios/Barras) — **mesmo com `Misturar: ON`**.
     3. **Filtro: Itens do Baú (`SAME_ITEMS`):** aceita somente itens com ID exatamente igual aos que já estão presentes dentro do baú.
     4. **Bloqueado (`BLOCKED`):** totalmente ignorado pelo Baú Mordomo (não guarda, não extrai, não organiza e não conta nos espaços livres).

---

## 4. Localização e Créditos

- Suporte completo a textos em **Português (`pt-BR`)** e **Inglês (`en-US`)**.
- Manter menção nos arquivos de documentação (`README.md`) à inspiração original: **EladKarni/ChestButler** (`https://github.com/EladKarni/ChestButler`).
