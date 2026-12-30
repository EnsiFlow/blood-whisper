# Audit de `blood-whisper`

## Périmètre et proposition de valeur

Audit statique du commit `6d590624ba4f07cd18e4b2a4e3bf69393fa5b447` (`main`, aligné sur `origin/main` au départ). Aucun code applicatif, asset ou configuration a été modifié. Le périmètre couvre le daemon Blood de 551 lignes, le capture C de 104 lignes, l'installeur de 81 lignes, le widget Quickshell de 460 lignes, les scripts de build et les artefacts binaires suivis. Les 44 fichiers suivis incluent la référence Blood locale ; il n'y a ni test applicatif ni configuration CI suivis.

`AUDIT_BLOOD_WHISPER_PLAN.md` était présent comme fichier non suivi au début de l'audit ; il est hors de cette PR. Les modifications de fichiers suivis étaient nulles.

Les mérites produit à conserver sont le traitement local du texte, le prébuffer de 300 ms, le catalogue de 38 packs, les retours sonores de start/stop/cancel/erreur et la structure Quickshell déjà séparée en widget, panneau et processus.

## Tableau de synthèse

Les efforts sont relatifs, pas des estimations validées : S = changement local, M = plusieurs sous-systèmes et tests, L = infrastructure ou provenance.

| ID | Priorité | Domaine | Impact utilisateur | Effort |
|---|---|---|---|---:|
| 1 | P1 | Cap et fin de flux | Dictée tronquée sans avertissement | S |
| 2 | P1 | Synchronisation et erreurs audio | Enregistrement invalide, état faux | M |
| 3 | P1 | Extraction et chargement des modèles | Démarrage opaque, punctuations perdues | M |
| 4 | P1 | Transcription et collage | Échec rapporté comme `OK empty`, texte perdu | M |
| 5 | P2 | Validation des packs et chemins | Injection sur CLI, suppression hors dossier | M |
| 6 | P2 | Langues et JSON | Faux `OK`, parsing QML cassé | M |
| 7 | P2 | Suppression et persistance | Pack actif perdu sans confirmation | M |
| 8 | P2 | Cycle de vie du daemon | CLI bloqué, socket retiré trop tôt | M |
| 9 | P2 | Installation et LFS | Installation minimale incomplète ou clone non buildable | M |
| 10 | P2 | Processus et configurations | Processus non ciblés, intégration manquante | M |
| 11 | P2 | UX Quickshell | Recommandation erronée, échecs cachés | M |
| 12 | P2 | Reproductibilité TinyASR et C générés | Build non réinspectable, version non contrôlée | L |
| 13 | P2 | Tests et CI | Régressions audio/protocole non détectées | L |
| 14 | P3 | Nettoyage et documentation | Maintenance et onboarding trompeurs | S |

## P1 — Corrections avant tout

### 1. Dépassement de 120 s tronqué silencieusement

**Faits.** `pulse.c:11` fixe le maximum à 120 s. `pulse.c:41-43` ne conserve un échantillon que si la longueur est déjà inférieure au maximum ; il n'y a ni signal vers le worker appelant ni état dédié. `main.blood:382-395` traitera le tampon partiel comme la dictée complète.

**Conséquence.** Une phrase dépassant la capacité est coupée sans avertissement. La longueur maximale n'est ni documentée ni configurable.

**Recommandation.** Refuser explicitement la nouvelle entrée au cap avec un état `ERR recording-too-long`, ou stopper la capture de manière accusée et le signaler dans `stop`. Une capacité configurable n'est pertinente que si les dictées longues sont un besoin produit. Ajouter un test avec un chunk franchissant le cap. **Effort S.**

### 2. Arrêt et acquisition non garants

**Faits.** `pulse.c:31-33` quitte le worker sur erreur de `pa_simple_read` ; `pulse.c:54-68` ne signale pas l'échec de création du flux. `main.blood:335-344` déclare néanmoins `capturing = true`.

`g_recording` est protégé par mutex dans `pulse.c:41-43` et `pulse.c:89-96`, mais `blood_whisper_audio_ptr()` et `blood_whisper_audio_len()` (`pulse.c:98-99`) ne le sont pas. `main.blood:384-393` attend 150 ms **avant** d'appeler l'arrêt, puis copie sans accusé de réception. L'accès aux tampons n'est donc ni synchronisé ni garanti comme complet au moment de la copie.

**Conséquence.** Une erreur de flux devient un enregistrement vide ; un arrêt immédiat peut lire un tampon incohérent. Les 150 ms ajoutées ne résolvent pas le problème et augmentent le délai avant l'arrêt effectif.

**Recommandation.** faire l'arrêt avant la lecture, remplacer l'attente arbitraire par un snapshot protégé ou par un accusé de réception de fin de flux, exposer l'erreur de création et de lecture, et renvoyer `ERR audio`. Tester start/stop immédiat, stop avant le premier chunk et erreur de flux. **Effort M.**

### 3. Extraction fallacieuse et chargement non propagé

**Faits.** `main.blood:90-97` copie octet par octet, ignore les erreurs d'écriture et écrit directement la destination finale. `main.blood:100-110` extrait systématiquement le pack français embarqué de 37 013 290 octets, le modèle de punctuations et le VAD, même sans pack actif. `main.blood:226-249` ne remonte pas l'échec du modèle ni de `tinyasr_set_para_file()` ; le modèle non chargé finit par produire un `ERR no model` générique.

**Conséquence.** Coût de démarrage et d'écriture inutiles pour un premier lancement, cache partiel possible, ponctuation silencieusement désactivée. Les mémoires et temps observés ne permettent pas de valider les affirmations de performance du README.

**Recommandation.** Extraire à la demande, seulement les assets présents et nécessaire, en écriture atomique. Distinguer `ERR assets`, `ERR model` et un avertissement explicite `ERR paragraphs`; ne jamais transformer une erreur de chargement en « prêt ». **Effort M.**

### 4. `OK empty` masque les échecs de transcription et de collage

**Faits.** `main.blood:346-380` retourne une chaîne vide si la session TinyASR ne se crée pas et interrompt le traitement JSON en cas de structure invalide. `main.blood:395-397` convertit cette chaîne vide en `OK empty`. Les erreurs de `wl-copy` sont ignorées dans `main.blood:312-318` et le code de sortie de `wtype` n'est pas examiné dans `main.blood:398-402`.

**Conséquence.** Une erreur de langue, de buffer ou de parsing devient un succès vide. Un texte transcrit peut ne pas atteindre le curseur sans indication.

**Recommandation.** Séparer explicitement « aucune parole » de `ERR audio`, `ERR language`, `ERR transcription` et `ERR clipboard`. Ne coller ni annoncer le succès que si le transbordement a réussi ; propager les erreurs de `wtype`. **Effort M.**

## P2 — Intégrité, robustesse et installation

### 5. Packs non validés, chemins et shell

**Faits.** `main.blood:185-198` interpole le nom du pack dans un `sh -c` exécutant `curl` et `gunzip`. `main.blood:155-163` et `main.blood:210-224` acceptent le chemin construit par `pack_file_path()`. Un nom CLI peut donc contenir des métacaractères ou des composantes `..` ; une citation non appariée suffit à changer la commande. La liste utilisée par l'interface est fixe (`BarWidget.qml:149-165`) et l'action est limitée à trois verbs (`BarWidget.qml:177-184`), donc le vecteur direct est principalement CLI ou un contenu de dossier.

**Recommandation.** Allowlist de codes de pack, interdiction de `/`, `..` et des noms ambigus, passage en arguments directs plutôt qu'en shell. Vérifier l'existence du pack avant activation. **Effort M.**

### 6. Langues arbitraires et JSON interpolé

**Faits.** `main.blood:272-285` recharge la langue sauvegardée sans appartenir au pack ; `main.blood:411-425` et `main.blood:542-544` acceptent tout code non vide. Une langue inconnue peut donc recevoir un `OK` avant un `OK empty`.

`main.blood:166-183`, `main.blood:288-303` et `main.blood:417` construisent du JSON par interpolation. Les noms de fichiers, la langue sauvegardée et `d.lang` ne sont pas échappés ; un guillemet dans un nom `a" .tzf` ou une langue peut empêcher le `JSON.parse` de `BarWidget.qml:207-212` et 236-244.

**Recommandation.** Validateurs contre `tinyasr_lang_count()` et `tinyasr_lang()` ; sauvegarde et `set-lang` refusent les codes inconnus ; repli explicite. Encoder avec `std.json` au lieu de concaténer. Tester `LC_ALL` surchargeant `LANG`, les codes invalides, une langue avec citation et un pack `a" .tzf`. **Effort M.**

### 7. Suppression irreversible et pack actif non protégé

**Faits.** `main.blood:210-224` ignore l'échec de suppression, choisit le premier pack restant dans l'ordre du dossier, efface la langue et retourne toujours 0, y compris pour le pack actif ou le dernier pack. `main.blood:532-541` ne vérifie pas que le pack choisi existe et ignore l'écriture de l'actif. Le bouton de suppression QML déclenche l'action sans confirmation (`BarWidget.qml:350-367`).

**Conséquence.** Un clic peut effacer le pack actif sans avertissement ; un retour 0 ne prouve ni la persistance ni l'existence du nouveau pack.

**Recommandation.** Confirmation nommant le pack actif et le repli, refus ou avertissement explicite pour le dernier pack, vérification de l'existence, suppression vérifiable et activation changée après persistance réussie. Tester abandon, suppression inactive, pack actif, pack unique et échec de `Fs.remove`. **Effort M.**

### 8. `daemon` n'est pas encore idempotent et les CLI n'ont pas de timeout

**Faits.** `main.blood:438-449` sonde un daemon existant sans timeout ; `main.blood:452-470` retire le socket avant bind si le ping ne répond pas. Une reprise concourrente peut donc retirer un socket viable. `main.blood:504-517` attend sans borne une réponse du daemon ; un daemon bloqué pendant les 50 ms de polling n'est pas pour autant détecté comme incapable de traiter une commande.

**Recommandation.** Verrou et identifiant de daemon, reprise protégée, ping avec délai, suppression du socket uniquement si le daemon existant ne répond pas, et timeout sur les commandes. Ne conserver le mot « idempotent » dans le README qu'après cette protection. **Effort M.**

### 9. Installation sous-dépendante et C sous LFS

**Faits.** `install.sh:10-16` n'installe que `libpulse`, `wl-clipboard` et `wtype`, tandis que `README.md:42-45` affirme que `clang`, `curl` et `gzip` sont vérifiés et installés automatiquement. Ni Git LFS, ni `paplay` (utilisé par `main.blood:319-325`), ni Hyprland/`hyprctl`, ni `omarchy-restart-shell` ne sont dans cette prévalidation.

`.gitattributes:3` applique LFS à `*.c`, y compris au manuscrit `pulse.c`. `models.c` et `sounds.c` sont nécessaires au build (`package.blood:8-10`) et sont bien sous LFS. Un clone sans LFS peut recevoir des pointeurs ; `git lfs fsck` local ne valide pas ce scénario.

**Recommandation.** Table explicite de prérequis, preflight fail-fast, installation des packages manquants et détection des pointeurs LFS. Ne pas faire dépendre le C manuscrit de LFS ; documenter Git LFS comme prérequis de clone. **Effort M.**

### 10. Compilation, arrêt forcé et intégration conditionnelle

**Faits.** `install.sh:17-24` cherche un binaire Blood sous `$HOME/.blood`, `/usr` et `/opt` et remplace le lien `~/.local/bin/blood` au lieu de préférer l'exécutable du `PATH`. `install.sh:31-32` utilise un `pkill -9 -f "blood-whisper"` trop large.

`install.sh:40-52`, `install.sh:60-68` n'écrivent `shell.json`, l'autostart et les bindings que si les fichiers existent. L'installation peut afficher « complète » sans intégration ni avertissement. Les échecs de `hyprctl` et `omarchy-restart-shell` sont silencieusement avalés (`install.sh:76-79`).

**Recommandation.** Utiliser le `PATH`, ne compiler/installer le compilateur qu'en cas d'absence, remplacer le `pkill` par un service utilisateur systemd ou à un PID/identifiant de service, créer les configurations manquantes ou échouer avec une action explicite. Vérifier le daemon après démarrage. **Effort M.**

### 11. UX et maintenance Quickshell

**Faits.** Le QML normalise uniquement les deux premières lettres de `Qt.locale().name` (`BarWidget.qml:15-23`) pendant que le daemon applique une priorisation `LC_ALL`/`LANG` (`main.blood:113-129`). Les algorithmes divergent ; `nb` tombe sur le pack anglais comme `tr`, `ka`, `hi` et `id`, malgré les packs directs correspondants. Les huit langues de `t()` correspondent au README ; ce n'est pas un défaut.

`BarWidget.qml:177-184` reconstruit une commande shell et `BarWidget.qml:246-253` ne regarde pas le code de sortie. Une erreur de téléchargement ou de suppression n'est donc pas distinguée dans l'état. La suppression est immédiate, sans confirmation.

Le timer de 250 ms (`BarWidget.qml:261-267`) réactive le statut même panneau fermé. Les dictionnaires sont recréés à chaque appel de `t()` ou `fullLangName()` (`BarWidget.qml:25-47` et 50-128).

**Recommandation.** Faire calculer la recommandation par le daemon, gérer `nb` et les aliases, exposer un résultat structuré et un message visible, demander confirmation avant suppression. Ne lancer le polling panneau concerné que lorsque le panneau est ouvert ; déplacer les dictionnaires en constantes. Tester `LC_ALL`, `nb`, `pl`, `pt-BR` et `zh-CN`. **Effort M.**

### 12. TinyASR et C générés ne sont pas reproductibles depuis les fichiers suivis

**Faits.** `models.c` et `sounds.c` sont volumineux mais ne sont accompagnés d'aucun générateur, recette, hash des assets ou version d'archive. `package.blood:8-10` les compile et lie `libtinyasr.a` ; `models.c:649361-649375` montre le décodage embarqué des assets. `README.md:80` se contente de « Precompiled TinyASR static library » ; l'archive contient des objets Rust et non une source reconstruible ici. La version du package (`package.blood:3`, 0.1.0) ne correspond pas au manifeste (`omarchy-plugin/blood.whisper/manifest.json:5`, 1.1.0).

**Recommandation.** Publier le commit/source de TinyASR, la commande de build, une version d'archive, les conditions de compatibilité, les checksums et les artefacts par architecture. Versionner le générateur des C et les hash des assets. Appeler `tinyasr_version()` avant chargement. Choisir une version unique ou un processus de release. Ne pas présumer de la reproductibilité des binaires sans ces éléments. **Effort L.**

## Prévention et nettoyage

### 13. Tests et CI minimum

**Faits.** Le seul fichier de tests trouvé est un exemple de skill Blood. Il n'y a pas de test applicatif ni de CI suivis.

**Recommandation.** Ajouter des tests Blood pour `system_lang_prefix()`/`recommended_pack_for_system()`, la validation des langues, l'encodage JSON, l'extraction avec `MemFs`, le dispatch des commands, la suppression de pack et le cap audio. Ajouter un test d'intégration CLI avec de faux `hyprctl`, `wtype`, `paplay` et `curl`.

La CI minimale peut être : checkout LFS, `bash -n install.sh`, `clang -fsyntax-only pulse.c`, `jq` du manifeste, `blood check`, `blood lint`, tests Blood. Ajouter `qmllint` si l'outil est disponible. Dans un environnement autorisé, exécuter TSan/ASAN sur start/stop/cap. **Effort L.**

### 14. Gains rapides et documentation

**Faits.** `main.blood:336-337` duplique le test `d.models == 0`. `main.blood:530-543` contient deux paires `remove-lang`/`use-pack` ; la seconde est morte. Le README omet `use-pack` bien que le QML l'utilise, le nombre 38 est codé en dur au lieu de dériver de `allOfficialPacks`, et `README.md:23` affirme « Zero cloud requests » alors que `main.blood:189-194` télécharge des packs depuis `raw.githubusercontent.com`.

**Recommandation.** Supprimer les branches mortes, documenter `use-pack`, dériver le catalogue official et remplacer la formulation par « transcription locale ; installation des packs optionnels en ligne ». **Effort S.**

## Séquence d'exécution

1. **Sécurité audio et fiabilité** : cap explicite, arrêt accusé, erreurs de flux, extraction atomique, propagation des échecs TinyASR/paragraphes et collage.
2. **Intégrité du daemon** : allowlist de packs, validation des langues, JSON standard, suppression confirmée, `use-pack` vérifié, idempotence et timeouts.
3. **Expérience et reproductibilité** : alignment des dépendances, LFS, service/processus, configurations manquantes, UX QML, source TinyASR, générateurs et versions.
4. **Prévention** : tests unitaires et d'intégration, CI minimale, TSan/ASAN où autorisé, nettoyage et docs.

## Checks exécutés et limitations

Exécutés après la dernière modification des fichiers sources, qui n'y en a eu aucune :

- `bash -n install.sh` : OK.
- `clang -std=c11 -Wall -Wextra -Wpedantic -fsyntax-only pulse.c` : aucun diagnostic.
- `jq empty omarchy-plugin/blood.whisper/manifest.json` : JSON valide.
- `git lfs ls-files` et `git lfs fsck` : `models.c`, `pulse.c` et `sounds.c` sous LFS ; `Git LFS fsck OK`.
- `git check-attr filter -- pulse.c models.c sounds.c` : les trois ont le filtre `lfs`.
- `git diff --check` : OK avant l'ajout de cet audit.
- `blood --read-only-store --json check` : refus `host_refused`, message `--read-only-store checkout differs from the accepted head`. Il n'y a donc pas de validation compiler du working tree.
- `qmllint` n'est pas installé ; ni test runtime ni test UI n'a été lancé.
- `git status --short --branch` : sur `main`, uniquement le fichier non suivi `AUDIT_BLOOD_WHISPER_PLAN.md` ; aucun fichier suivi modifié.

Aucun build, daemon, capture PulseAudio, transcription, collage, interface Quickshell, TSan, ASAN, benchmark ou mesure de latence/mémoire n'a été exécutée. Les affirmations de 60 MB RAM, de latence quasi nulle et d'absence de fuites restent des déclarations du README non vérifiées.
