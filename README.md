# Blood Whisper

**Blood Whisper** est un utilitaire de dictée vocale ultra-rapide et 100 % hors-ligne pour Linux (**Hyprland** / **Omarchy**), inspiré de Superwhisper.

Écrit en **Blood** et **C**, il s'appuie sur le moteur neuronal **TinyASR** (le moteur vocal de Telegram Desktop) et s'intègre nativement dans la barre supérieure d'Omarchy (**Quickshell**) avec un gestionnaire graphique de **38 packs de langues officiels**.

---

## Aperçu

### Panneau natif Omarchy (Sélecteur de langue & 38 packs officiels)
![Panneau Blood Whisper dans Omarchy](assets/screenshot-1.png)

### Indicateur visuel Hyprland (Fenêtre au repos vs Dictée active avec halo rouge ciblé)

| Fenêtre active au repos | Dictée en cours (`Right Alt` maintenu) |
| :---: | :---: |
| ![Fenêtre normale](assets/screenshot-2.png) | ![Fenêtre avec bordure et halo rouge](assets/screenshot-3.png) |

---

## Fonctionnalités

- **100 % Local & Hors-ligne :** Aucune donnée envoyée dans le cloud. Tout s'exécute en local en RAM avec une latence quasi nulle.
- **Panneau natif Omarchy (Quickshell) :**
  - **Interface multilingue automatique (8 langues) :** S'adapte automatiquement à la locale du PC (`en`, `fr`, `de`, `es`, `it`, `pt`, `ru`, `ja`).
  - **Pack recommandé auto-détecté :** Détecte la langue de votre système (`LANG` / `LC_ALL`) pour suggérer et installer le pack idéal en un clic.
  - **Gestionnaire complet des 38 packs officiels Telegram / TinyASR :** Téléchargez, basculez ou supprimez n'importe quel pack de langues directement depuis le menu (avec infobulles détaillées au survol).
- **Capture audio temps réel en RAM (`PulseAudio` / `PipeWire`) :** Thread C dédié (`pulse.c`) à faible latence (10 ms) avec un **pré-buffer circulaire de 300 ms** en RAM pour ne jamais couper la première syllabe.
- **Push-to-Talk Hyprland sans décalage :**
  - Maintenir **Right Alt (`Alt_R`)** : illumine la fenêtre active d'une bordure et d'un halo rouge translucide (`decoration.shadow.color_inactive` transparent) sans redimensionner la fenêtre.
  - Relâcher **Right Alt (`Alt_R`)** : transcrit avec ponctuation automatique (`tinypar.tpar`) et colle directement au curseur.
  - **Échap (`Esc`)** : annule la dictée en cours.
- **Collage intelligent Wayland :** Utilise `wl-copy` + `wtype`, en basculant automatiquement sur `Ctrl+Shift+V` dans les terminaux (`foot`, `ghostty`, `kitty`, `alacritty`, `wezterm`) et `Ctrl+V` dans les navigateurs et éditeurs.

---

## Architecture du projet

```text
blood-whisper/
├── main.blood              # Démon Unix socket, IPC Hyprland, gestion des packs & transcription
├── pulse.c                 # Thread C de capture audio temps réel (libpulse-simple + pré-buffer 300 ms)
├── models.c                # Données binaires embarquées (VAD + ponctuation + sons WAV)
├── sounds.c                # Effets sonores embarqués (start, stop, cancel, error)
├── tinyasr.h               # En-têtes C de la bibliothèque TinyASR
├── libtinyasr.a            # Bibliothèque statique TinyASR
├── package.blood           # Configuration du paquet et de l'édition de liens Blood
├── install.sh              # Script complet de compilation, installation et configuration Omarchy
├── assets/                 # Captures d'écran du panneau et de l'indicateur visuel Hyprland
├── models/                 # Modèles sources de base
├── sounds/                 # Fichiers audio WAV sources
└── omarchy-plugin/
    └── blood.whisper/      # Plugin Quickshell pour la barre supérieure Omarchy
        ├── manifest.json
        └── BarWidget.qml
```

---

## Prérequis

- **Système :** Arch Linux / Omarchy (Wayland + Hyprland 0.55+ Lua)
- **Compilateur :** [Blood](https://github.com) (`v0.0.26+`) et `clang`
- **Paquets système :** `libpulse`, `wl-clipboard`, `wtype`, `curl`, `gzip` (installés automatiquement par `install.sh`)

---

## Installation rapide

```bash
git clone https://github.com
cd blood-whisper
chmod +x install.sh
./install.sh
```

Le script `install.sh` automatise toutes les étapes :
1. Installe les dépendances système manquantes (`libpulse`, `wl-clipboard`, `wtype`).
2. Compile le binaire autonome et l'installe dans `~/.local/bin/blood-whisper`.
3. Déploie le plugin Quickshell dans `~/.config/omarchy/plugins/blood.whisper` et l'ajoute à `~/.config/omarchy/shell.json`.
4. Configure le démarrage automatique (`~/.config/hypr/autostart.lua`) et les raccourcis Push-to-Talk (`~/.config/hypr/bindings.lua`).
5. Démarre le démon en arrière-plan et recharge la barre Omarchy.

*(Au premier lancement, ouvrez simplement l'icône micro dans votre barre supérieure et cliquez sur **Recommended** pour télécharger le pack vocal correspondant à la langue de votre PC).*

---

## Utilisation en ligne de commande (CLI)

Toutes les actions sont accessibles depuis le panneau graphique Omarchy, mais peuvent également être pilotées via le terminal :

| Commande | Description |
| :--- | :--- |
| `blood-whisper daemon` | Démarre le démon en arrière-plan (idempotent). |
| `blood-whisper start` | Active le halo rouge Hyprland et démarre la capture audio. |
| `blood-whisper stop` | Restaure la fenêtre, draine le tampon, transcrit et colle au curseur. |
| `blood-whisper cancel` | Annule la dictée en cours sans transcrire. |
| `blood-whisper status` | Retourne l'état et la langue active en JSON (`{"status":"idle","lang":"fr"}`). |
| `blood-whisper langs` | Liste les langues disponibles dans le pack actif. |
| `blood-whisper set-lang <code>` | Change la langue de transcription active (`fr`, `en`, `de`, `es`, etc.). |
| `blood-whisper packs` | Liste les packs installés sur le disque et le pack actif. |
| `blood-whisper install-auto` | Télécharge automatiquement le pack officiel correspondant à la variable `LANG` du PC. |
| `blood-whisper install-lang <pack>` | Télécharge et active un pack officiel depuis [dkaraush/tinyasr](https://github.com). |
| `blood-whisper remove-lang <pack>` | Supprime un pack installé et bascule sur le suivant s'il en reste un. |
| `blood-whisper quit` | Arrête proprement le démon et libère la mémoire. |

---

## Performances & Mémoire

- **Empreinte RAM :** ~60 Mo au repos (modèle TinyASR actif + buffer circulaire audio statique de 7,7 Mo, zéro fuite mémoire).
- **Pré-buffer circulaire :** 300 ms (`4800` échantillons à 16 kHz) conservés en permanence en RAM pour une capture instantanée dès l'appui sur la touche.
- **Taille du binaire :** ~52,7 Mo (exécutable natif autonome).
