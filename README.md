<p align="center">
  <img src="assets/icon.png" alt="ChestButler Icon" width="140" />
</p>

<h1 align="center">ChestButler — RuneScape: Dragonwilds</h1>

<p align="center">
  Mod para <strong>RuneScape: Dragonwilds</strong> que adiciona o <strong>Baú Mordomo</strong> construível para distribuir, buscar, extrair e organizar itens entre todos os baús próximos.
  <br />
  Inspirado em <a href="https://github.com/Buloque/ChestButlerHytale">ChestButlerHytale</a> / <a href="https://github.com/EladKarni/ChestButler">EladKarni/ChestButler</a>.
</p>

---

## Funcionalidades

- **Peça construível dedicada (Baú Mordomo):**
  - Aparece na aba **Armazenamento** do menu de construção (reutilizando o modelo 3D do Baú de Freixo, com ícone próprio de aura dourada).
  - Mesma receita de construção e desbloqueio condicional do Baú de Freixo (só é liberado quando o Baú de Freixo também estiver desbloqueado).
- **Distribuição automática e controles no Baú Mordomo:**
  - **Guardar** (ou atalho `Ctrl+F7`): distribui os itens do Baú Mordomo para os baús comuns num raio de **24 metros**, respeitando prioridade (mesmo item → mesmo tipo → categoria → vazio) e completando pilhas parciais.
  - **Organizar:** consolida pilhas parciais, move itens para baús dedicados e ordena por categoria/nome.
  - **Pegar Tudo:** envia os itens da sua mochila para o Baú Mordomo, com opção **Barra Rápida** para incluir ou preservar os slots rápidos.
  - **Misturar (ON/OFF)** e **Auto-guardar** ao fechar a janela.
- **Extrator da Rede:**
  - Lista agregada de todos os itens nos baús próximos com ícones reais, busca **sem diferenciar acentos ou maiúsculas**, barra de rolagem nativa e atalhos rápidos:
    - **Clique Esquerdo:** puxa `1` unidade
    - **Shift + Clique Esquerdo:** puxa `1 pilha`
    - **Clique Direito:** abre prompt para escolher a quantidade
    - **Shift + Clique Direito:** puxa **tudo** daquele item
- **Filtros por baú (a até 24 m do Baú Mordomo):**
  - **Padrão:** agrupa por categoria; aceita sobras quando *Misturar* está ligado.
  - **Só Mesmo Tipo:** aceita apenas a mesma categoria do que já está dentro.
  - **Itens do Baú:** aceita apenas itens idênticos aos que já estão dentro.
  - **Bloqueado:** o Baú Mordomo ignora este baú completamente.
- **Privacidade, Multiplayer e Idiomas:**
  - Nunca lê, lista, extrai ou altera **baús privados** (`Privado`) nem baús trancados por outro jogador.
  - Compatível com coop: **Host e Clientes** devem ter o mod instalado; os filtros por baú (`settings.txt`) são salvos localmente por jogador.
  - **Detecção automática de idioma (12 línguas):** detecta o idioma ativo do jogo automaticamente (`en`, `pt`, `es`, `fr`, `de`, `it`, `pl`, `ru`, `ja`, `ko`, `zh-Hans`, `zh-Hant`), atualizando toda a UI e o nome/descrição do Baú Mordomo.

---

## Screenshots

### Janela completa do Baú Mordomo in-game
![Baú Mordomo in-game](docs/screenshots/butler-ui.jpg)

### Extrator da Rede com busca e ícones
![Extrator da Rede](docs/screenshots/extractor-list.jpg)

---

## Instalação

### Pré-requisito
- **[RE-UE4SS](https://github.com/UE4SS-RE/RE-UE4SS)** instalado em `RSDragonwilds\Binaries\Win64\`.

### Passos
1. Baixe o arquivo `ChestButler-v1.1.0.zip` na página de [**Releases**](https://github.com/Buloque/ChestButlerDragonwilds/releases).
2. Extraia a pasta `RSDragonwilds` do `.zip` diretamente dentro da pasta raiz do jogo (ex.: `D:\SteamLibrary\steamapps\common\RSDragonwilds\`), mesclando as pastas quando solicitado.
3. Verifique se os arquivos foram copiados para os 3 destinos:
   - `RSDragonwilds\Binaries\Win64\ue4ss\Mods\ChestButler\` (`enabled.txt` + `Scripts\`)
   - `RSDragonwilds\Content\Paks\~mods\RSDragonwilds-Z_ChestButler_P.{pak,utoc,ucas}`
   - `RSDragonwilds\Plugins\Amd\FSR\AssetRegistry.bin`
4. Abra o jogo normalmente.

---

## Desenvolvimento e Testes

Toda a lógica pura da rede (`domain/`) é desacoplada da Unreal Engine e coberta por testes automatizados:

```powershell
lua tests/run.lua   # 20/20 testes de domínio (distribuição, mistura, busca, organização)
lua tests/mod.lua   # 20/20 cenários de integração com simulação de UI/UE4SS, multiplayer e i18n
```

---

## Licença

[MIT](LICENSE)
