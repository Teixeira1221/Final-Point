<div align="center">

<img src="final_point_menu.png" alt="FINAL POINT" width="720">

# FINAL POINT

**An original 2D pixel-art action-adventure game, made with Godot 4.**

My Final Aptitude Project (PAP) for the Professional Course in Management and Programming of Computer Systems. It was **graded 20/20**.

[![Download](https://img.shields.io/badge/Download-Windows-a52c35?style=for-the-badge&logo=windows&logoColor=white)](https://github.com/Teixeira1221/Final-Point/releases/latest)
[![Website](https://img.shields.io/badge/Official_website-c6a77b?style=for-the-badge&logo=githubpages&logoColor=black)](https://teixeira1221.github.io/Final-Point/)

![Godot](https://img.shields.io/badge/Godot_4-478CBF?logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/GDScript-355570?logo=godotengine&logoColor=white)
![Status](https://img.shields.io/badge/version-1.0.0-success)

</div>

---

## 📖 Story

In a world where letters and punctuation marks are alive, the **final point (`.`)**, son of `?` and `!`, sets out on a journey. After **the Comma** accuses his parents, **Z** sends his generals **A** and **T** after them. The final point has to find out the truth and fight everyone who stands in his way.

## 🎮 Screenshots

| Exploration | Boss battle |
|---|---|
| <img src="https://github.com/user-attachments/assets/71b550e3-c337-45c9-a04c-91ae2a141709" alt="Exploration"> | <img src="https://github.com/user-attachments/assets/57bd6078-69cb-4880-abba-65e079ef21d9" alt="Boss battle"> |

<img src="https://github.com/user-attachments/assets/50c74bf5-a6b8-44da-b117-78be29ebefe4" alt="Main menu">

## ⚔️ Features

- **Exploration** through hand-made scenes: home, forest, caves and boss arenas
- **Melee combat** with attack animations and hit detection
- **Dodge** to avoid enemy attacks
- **Boss fights** against the Comma, A, T and Z, each with their own patterns
- **Healing, items and an inventory**
- **Upgrades** and collectible artefacts
- **Checkpoints**, a pause menu, scene transitions, and music that switches between exploration and boss tracks
- Main menu with new game, continue and settings

## 🕹️ Controls

| Action | Key |
|---|---|
| Move | `A` / `D` or `←` / `→` |
| Jump | `Space` |
| Attack | `Left click` |
| Dodge | `Shift` |
| Interact | `E` |
| Use item | `Q` |
| Inventory | `F` |

## ⬇️ How to play

1. Go to [**Releases**](https://github.com/Teixeira1221/Final-Point/releases/latest).
2. Download `FINAL_POINT.exe` **and** `FINAL_POINT.pck` and put them in the same folder.
3. Run `FINAL_POINT.exe`.

> Windows may show a SmartScreen warning because the game is not code-signed. Click **More info → Run anyway**.

### Open the project in Godot

1. Install [Godot 4](https://godotengine.org/download).
2. Clone the repository: `git clone https://github.com/Teixeira1221/Final-Point.git`
3. In Godot, click **Import**, select `project.godot` and press **F5**.

## 🛠️ Technical overview

| Area | Implementation |
|---|---|
| Engine | Godot 4 (GL Compatibility renderer) |
| Language | GDScript |
| Global systems | Autoload singletons: `GameManager` (game state), `MusicManager`, `Transition` (scene fades), `Pausa` (pause menu), `HUD_PAP` |
| Player | `CharacterBody2D` controller with movement, jump, attack, dodge and death animations |
| Enemies & bosses | A script per boss (`entities/`) with attack patterns, hitboxes and health bars |
| Items | Item database (`systems/item_database.gd`) used by the inventory and healing |
| Art | Pixel-art sprites and animations, plus illustrated key art |

## 👨‍💻 Author

**Gabriel Duarte Teixeira** · [Portfolio](https://teixeira1221.github.io/developer-portfolio/) · [GitHub](https://github.com/Teixeira1221)

<details>
<summary>🇵🇹 Versão em português</summary>

**FINAL POINT** é um jogo 2D em pixel art, desenvolvido em Godot como Projeto de Aptidão Profissional (PAP), com nota final de **20/20**.

O protagonista é o ponto final (`.`), filho dos símbolos `?` e `!`. Depois de uma acusação feita pela Vírgula, Z envia A e T atrás dos seus pais. O ponto final parte numa jornada para descobrir a verdade e enfrentar os perigos deste mundo.

**Jogabilidade:** exploração, combates contra inimigos e bosses, esquivas, sistema de cura, itens e melhorias.

**Como jogar:** descarrega `FINAL_POINT.exe` e `FINAL_POINT.pck` da página [Releases](https://github.com/Teixeira1221/Final-Point/releases/latest), coloca os dois ficheiros na mesma pasta e abre o `.exe`.

</details>
