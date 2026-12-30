# Blood Whisper

**Blood Whisper** est un utilitaire de dictée vocale ultra-rapide et 100 % hors-ligne pour Linux (**Hyprland** / **Omarchy**), inspiré de Superwhisper.

Écrit en **Blood** et **C**, il embarque directement le moteur neuronal **TinyASR**, le modèle de reconnaissance vocale français (`fr-de.tzf`), le modèle de ponctuation automatique (`tinypar.tpar`), la détection vocale (`silero_vad.onnx`) ainsi que les retours sonores dans un **exécutable unique et autonome**.

---

## Fonctionnalités

- **100 % Local & Hors-ligne :** Aucune donnée envoyée sur le cloud. Tout s'exécute localement en RAM avec une latence quasi nulle.
- **Exécutable unique autonome :** Les modèles IA et les effets sonores sont compilés directement dans le binaire (`models.c`) et extraits automatiquement dans `~/.cache/blood-whisper/` au premier démarrage.
- **Capture audio temps réel sans latence (`PulseAudio` / `PipeWire`) :** Thread C dédié (`pulse.c`) à faible latence (10 ms) avec un **pré-buffer circulaire de 300 ms** en RAM pour ne jamais couper la première syllabe à l'appui de la touche.
- **Push-to-Talk natif Hyprland :**
  - Maintenir **Alt Droite (`Alt_R`)** : déclenche l'enregistrement, joue un son discret (`start.wav`) et illumine la fenêtre active d'une bordure et d'un halo rouge translucide sans décaler l'affichage.
  - Relâcher **Alt Droite (`Alt_R`)** : joue `stop.wav`, finalise la transcription avec ponctuation automatique et colle le texte directement à l'emplacement du curseur.
- **Collage intelligent Wayland :** Utilise `wl-copy` et `wtype`, en basculant automatiquement sur `Ctrl+Shift+V` dans les terminaux (`foot`, `ghostty`, `kitty`, `alacritty`, `wezterm`) et `Ctrl+V` dans les navigateurs et éditeurs.
- **Intégration native Omarchy (Quickshell) :** Inclut un widget de barre supérieure (`omarchy-plugin/blood.whisper`) affichant l'état du démon en temps réel (`idle`, `recording`, `offline`).

---

## Architecture du projet

```text
blood-whisper/
├── main.blood              # Logique principale : démon Unix socket, IPC Hyprland, transcription & collage
├── pulse.c                 # Thread C de capture audio temps réel (libpulse-simple + pré-buffer 300 ms)
├── models.c                # Données binaires embarquées (modèles IA + fichiers audio WAV)
├── tinyasr.h               # En-têtes C de la bibliothèque TinyASR
├── libtinyasr.a            # Bibliothèque statique TinyASR
├── package.blood           # Configuration du paquet et de l'édition de liens Blood
├── install.sh              # Script complet de compilation, installation et configuration Hyprland
├── models/                 # Modèles sources (fr-de.tzf, tinypar.tpar, silero_vad.onnx)
└── omarchy-plugin/
    └── blood.whisper/      # Plugin Quickshell pour la barre supérieure Omarchy
        ├── manifest.json
        └── BarWidget.qml
```

---

## Prérequis

- **Système :** Arch Linux / Omarchy (Wayland + Hyprland 0.55+ Lua)
- **Compilateur :** [Blood](https://github.com) (`v0.0.26+`) et `clang`
- **Dépendances système :**
  - `pipewire-pulse` / `libpulse` (`paplay` et `libpulse-simple`)
  - `wl-clipboard` (`wl-copy`)
  - `wtype` (injection clavier Wayland)
  - `uwsm` (gestion de session Wayland sous Omarchy)

Installation des dépendances sous Arch / Omarchy :

```bash
sudo pacman -S --needed libpulse wl-clipboard wtype
```

---

## Installation rapide

Le script `install.sh` automatise la compilation du binaire autonome, son installation dans `~/.local/bin/blood-whisper`, le déploiement du plugin Quickshell et l'ajout des raccourcis Hyprland :

```bash
git clone https://github.com<votre-utilisateur>/blood-whisper.git
cd blood-whisper
chmod +x install.sh
./install.sh
```

### Activer l'icône dans la barre Omarchy (`~/.config/omarchy/shell.json`)

Ajoutez `"blood.whisper"` dans la section `"right"` de votre barre ainsi que dans la liste `"plugins"` de `~/.config/omarchy/shell.json` :

```json
{
  "bar": {
    "layout": {
      "right": [
        { "id": "omarchy.tray" },
        { "id": "blood.whisper" },
        { "id": "omarchy.camera" }
      ]
    }
  },
  "plugins": [
    { "id": "blood.whisper" }
  ]
}
```

Rechargez ensuite le shell Omarchy :

```bash
omarchy-restart-shell
```

---

## Configuration Hyprland (Lua API)

Si vous souhaitez personnaliser la touche Push-to-Talk dans `~/.config/hypr/bindings.lua` :

```lua
-- Maintenir Alt Droite : démarrer la dictée
hl.bind("Alt_R", hl.dsp.exec_cmd("blood-whisper start"), { ignore_mods = true })

-- Relâcher Alt Droite : arrêter, transcrire et coller
hl.bind("Alt_R", hl.dsp.exec_cmd("blood-whisper stop"), { release = true, ignore_mods = true })

-- Optionnel : annuler la dictée en cours avec Échap
hl.bind("Escape", hl.dsp.exec_cmd("blood-whisper cancel"))
```

Et dans `~/.config/hypr/autostart.lua` pour le démarrage automatique à l'ouverture de session :

```lua
o.launch_on_start("/home/ensy/.local/bin/blood-whisper daemon")
```

---

## Utilisation en ligne de commande (CLI)

Le binaire `blood-whisper` fonctionne en architecture client-démon via un socket Unix privé (`$XDG_RUNTIME_DIR/blood-whisper.sock`) :

| Commande | Description |
| :--- | :--- |
| `blood-whisper daemon` | Démarre le démon en arrière-plan et charge les modèles en RAM (idempotent). |
| `blood-whisper start` | Active le halo rouge Hyprland, joue `start.wav` et démarre la capture audio. |
| `blood-whisper stop` | Restaure la fenêtre, joue `stop.wav`, draine le tampon, transcrit et colle au curseur. |
| `blood-whisper cancel` | Annule l'enregistrement en cours sans transcrire et joue `cancel.wav`. |
| `blood-whisper status` | Retourne l'état courant au format JSON (`{"status":"idle"}` ou `{"status":"recording"}`). |
| `blood-whisper quit` | Arrête proprement le démon et libère la mémoire. |

---

## Performances & Mémoire

- **Empreinte RAM :** ~60 Mo au repos (modèles TinyASR chargés en mémoire + buffer audio fixe de 7,7 Mo, zéro fuite mémoire).
- **Pré-buffer circulaire :** 300 ms (`4800` échantillons à 16 kHz) conservés en permanence en RAM pour capturer instantanément le début des mots dès l'appui sur la touche.
- **Taille du binaire :** ~52,7 Mo (tout compris : code natif + modèles vocaux + sons WAV).

---

## Dépannage

- **Lancer manuellement le démon dans la session courante :**
  ```bash
  uwsm app -- ~/.local/bin/blood-whisper daemon
  ```
- **Vérifier que le démon répond :**
  ```bash
  blood-whisper status
  ```
- **Reconstruire et redéployer après une modification du code :**
  ```bash
  ./install.sh
  ```

---

## Ajouter d'autres langues (Packs officiels TinyASR / Telegram)

Par défaut, **Blood Whisper** embarque directement le pack **Français / Allemand (`fr-de`)** issu du dépôt officiel [dkaraush/tinyasr](https://github.com/dkaraush/tinyasr/tree/main/models) (le moteur vocal de Telegram).

### Changer de langue active
- **Via le panneau Omarchy :** Cliquez sur l'icône micro dans la barre supérieure et sélectionnez la langue voulue.
- **Via le terminal :**
  ```bash
  blood-whisper langs          # Affiche les langues du modèle actif
  blood-whisper set-lang de    # Bascule en allemand
  blood-whisper set-lang fr    # Revient en français
  ```

### Installer un autre pack linguistique en une commande

Vous pouvez télécharger et activer n'importe quel modèle officiel depuis [dkaraush/tinyasr/models](https://github.com/dkaraush/tinyasr/tree/main/models) sans recompiler le projet :

```bash
# Exemples de packs officiels disponibles :
blood-whisper install-lang en-es-it-pt   # Anglais, Espagnol, Italien, Portugais
blood-whisper install-lang en-ru-uk      # Anglais, Russe, Ukrainien
blood-whisper install-lang nl-sv-no-da-is-af  # Néerlandais, Suédois, Norvégien, Danois
blood-whisper install-lang ar            # Arabe
blood-whisper install-lang ja            # Japonais
blood-whisper install-lang zh            # Chinois

# Puis redémarrez le démon pour charger le nouveau pack :
blood-whisper quit && hyprctl dispatch "hl.dsp.exec_cmd('blood-whisper daemon')"
```

Pour revenir au pack Français/Allemand embarqué par défaut :

```bash
blood-whisper install-lang fr-de
blood-whisper quit && hyprctl dispatch "hl.dsp.exec_cmd('blood-whisper daemon')"
```
