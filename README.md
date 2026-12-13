<div align="center">

# ⚔️ Clash of Humans 🔮

### Dois amigos. Vinte e cinco salas. Cinco chefes.

*Um roguelike 2D de ação, visto de cima, feito em Godot 4.*
*Troque entre o **Cavaleiro** e o **Mago** no meio da luta e atravesse a floresta, o abismo e as terras congeladas.*

<br>

[![Baixar para Windows](https://img.shields.io/badge/⬇%20BAIXAR%20O%20JOGO-Windows-7b3fe4?style=for-the-badge)](https://github.com/AlberthyFerraz/Klash-of-Humans/releases/latest/download/ClashOfHumans-Windows.zip)

![Godot 4.7](https://img.shields.io/badge/Godot-4.7-478cbf?style=flat-square&logo=godotengine&logoColor=white)
![Plataforma](https://img.shields.io/badge/plataforma-Windows-0078d6?style=flat-square)
![Idioma](https://img.shields.io/badge/idioma-Português-2e9d4f?style=flat-square)
![Salas](https://img.shields.io/badge/salas-25-d9a520?style=flat-square)

<br>

<img src="docs/screenshots/01_menu.png" width="85%" alt="Tela inicial do Clash of Humans">

</div>

---

## 📥 Como baixar e jogar (2 minutos)

1. Clique no botão roxo **BAIXAR O JOGO** lá em cima (ou vá em **[Releases](https://github.com/AlberthyFerraz/Klash-of-Humans/releases/latest)** e baixe `ClashOfHumans-Windows.zip`).
2. Clique com o botão direito no arquivo baixado → **Extrair tudo…** → **Extrair**.
3. Abra a pasta e dê dois cliques em **`ClashOfHumans.exe`**.

> [!TIP]
> Se o Windows mostrar **"O Windows protegeu o computador"**, clique em **Mais informações** → **Executar assim mesmo**.
> Isso aparece porque o jogo não tem assinatura digital paga, não porque tem algo errado.

Não precisa instalar nada: nem Godot, nem programa extra. Funciona em Windows 10 e 11 com qualquer placa de vídeo que rode OpenGL 3.3.

---

## 🎮 O que é o jogo

Você controla **dois heróis ao mesmo tempo**, mas só um fica em campo. Aperte **Espaço** para trocar na hora certa:

| | Herói | Estilo |
|:---:|---|---|
| 🛡️ | **Cavaleiro** | Corpo a corpo, muita vida, quebra escudos e estátuas |
| 🔥 | **Mago** | Bolas de fogo de longe, mais rápido, derrete gelo |

Cada sala tem uma leva de monstros. Venceu todos? Abre um **baú** e o **portal** para a próxima sala.
Se um herói cair, o outro assume — e o caído levanta na sala seguinte.

<div align="center">
<img src="docs/screenshots/02_combate.png" width="85%" alt="Combate na floresta">
</div>

### 🗺️ Três atos

| Ato | Salas | Cenário | Chefes |
|---|:---:|---|---|
| **I — A Floresta** | 1 a 10 | Ruínas na mata | Orc Brutal |
| **II — O Abismo** | 11 a 20 | Masmorra roxa com cristais | Rei Corrompido |
| **III — Terras Congeladas** | 21 a 25 | Ruínas de gelo com neve caindo | **Rainha da Nevasca** |

<div align="center">
<img src="docs/screenshots/05_abismo.png" width="49%" alt="Ato 2, o Abismo">
<img src="docs/screenshots/06_chefe_final.png" width="49%" alt="Chefe final, a Rainha da Nevasca">
</div>

> A **Rainha da Nevasca** tem **3 barras de vida** e fica imune enquanto existir uma **Joia de Gelo**. Quebre as joias, ataque na janela… e prepare-se: elas voltam.

### 🪽 Ilha Celestial e a Mercadora

A cada 3 salas (e depois de cada chefe) o portal leva a uma ilha flutuante. Lá você recupera vida e compra
**melhorias permanentes** para a partida com a **Mercadora Celestial** (tecla **E**).

<div align="center">
<img src="docs/screenshots/03_loja.png" width="85%" alt="Loja da Mercadora Celestial">
</div>

### 🌌 Árvore de Habilidades sorteada

A cada partida o jogo **sorteia uma árvore para cada herói** — são **9 combinações**:

| Cavaleiro | Mago |
|---|---|
| ⚔️ **Aço** → Modo Berserk | 🐉 **Fogo** → Forma Dragão |
| ⚡ **Tempestade** → Forma de Raio | 💀 **Necromante** → recruta monstros que você matou |
| 🏯 **Samurai Shogun** → Parry no Shift e Forma **Oni** | ⏳ **Cronomante** → câmera lenta, paralisia e teleporte |

No centro ficam os nós de **conexão e sacrifício**, que ligam os dois heróis (como o *Pacto de Vínculo*).
Dá para **resetar** os pontos 3 vezes por partida e **sortear de novo** 1 vez.

<div align="center">
<img src="docs/screenshots/04_arvore.png" width="85%" alt="Árvore de habilidades">
</div>

---

## ⌨️ Controles

| Ação | Tecla |
|---|---|
| Mover | **W A S D** ou setas |
| Atacar (mira no mouse) | **Clique esquerdo** (segure para atacar sem parar) |
| Habilidade especial | **Clique direito** |
| Esquivar / Parry do Samurai | **Shift** |
| Trocar de herói | **Espaço** |
| Poção de vida · Pergaminho | **Q** · **F** |
| Comprar poção (30 ouro) | **R** |
| Falar com a Mercadora | **E** |
| Árvore de habilidades | **T** ou **Tab** |
| Forma do herói · Pacto | **C** · **V** |
| Pausar (como jogar, bestiário, wiki) | **Esc** ou **P** |

---

## 🛠️ Para quem quer mexer no código

O jogo foi feito no **[Godot 4.7](https://godotengine.org)** com GDScript.

1. Baixe este projeto: botão verde **Code** → **Download ZIP** (ou `git clone`).
2. Abra o Godot → **Importar** → escolha o `project.godot`.
3. Aperte **F5** para jogar.

| Pasta / arquivo | O que tem |
|---|---|
| `scripts/game.gd` | O coração do jogo: movimento, combate, inimigos, salas, HUD |
| `scripts/game_data.gd` | Loja, wiki de itens, bestiário e textos do "Como jogar" |
| `scripts/act3_data.gd` | Números do Ato 3 (inimigos, chefe, joias) — fácil de balancear |
| `scripts/skill_tree_data.gd` | Todas as árvores de habilidades |
| `scripts/tree_shogun.gd` · `tree_chrono.gd` · `skill_forms.gd` | Samurai/Oni, Cronomante, Raio e Necromante |
| `assets/sprites/` | Sprites que o jogo usa |
| `tools/` | Testes automáticos e scripts que recortam/desenham a arte |

📖 O **[Guia completo](docs/GUIA_COMPLETO.md)** explica cada inimigo, item, melhoria e nó da árvore em detalhe.

---

## 📄 O que é este arquivo (README)?

**README** quer dizer *"leia-me"*. É o primeiro arquivo que o GitHub mostra quando alguém abre um projeto:
serve como a "capa" do projeto, explicando **o que ele é**, **como baixar** e **como usar**.
Ele é escrito em **Markdown** — um texto simples em que `#` vira título, `**texto**` vira **negrito** e
`![](imagem.png)` mostra uma imagem. Para mudar esta página, basta editar o arquivo `README.md`.

---

<div align="center">

Feito com ❤️ e muitas bolas de fogo · Godot Engine 4.7

<sub>Projeto pessoal de estudo, sem fins comerciais.</sub>

</div>
