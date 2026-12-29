# Debout Bubu

Un réveil qui ne s'arrête que si on gagne un mini-jeu. Bubu, un lapin en feutrine, accompagne du coucher au lever.

**Essayer l'app : https://debout-bubu.vercel.app**

## L'installer sur son téléphone
**Android, le vrai réveil :** télécharge [debout-bubu.apk](https://github.com/EllaDev2026/debout-bubu/releases/download/apk/debout-bubu.apk), ouvre-le et accepte l'installation. Il est prévu pour sonner même si l'app est fermée.

**iPhone :**
1. Ouvre https://debout-bubu.vercel.app dans Safari.
2. Touche Partager, puis « Sur l'écran d'accueil », puis « Ajouter ».
3. Ouvre Bubu avec sa nouvelle icône et règle tes réveils.
4. La nuit, laisse Bubu ouvert, le téléphone branché et le son monté. L'écran reste allumé tout seul. Sur iPhone, Bubu ne sonne pas s'il est fermé.

L'app montre aussi ces étapes : bouton « Installer » sur la première page et dans les réglages.

## Les mises à jour
- **iPhone (et site) :** rien à réinstaller. Fermer Bubu, le rouvrir, et la nouvelle version est là.
- **Android :** toucher « Mettre à jour » dans l'app, puis ouvrir le fichier téléchargé.
- **Pour annoncer une nouveauté :** augmenter le numéro dans `lib/version.dart`, `web/derniere-version.json` et `pubspec.yaml` (après le `+`). Dans le fichier json, `site` prévient les iPhone et `version` prévient les Android : on ne change `version` que si Android a besoin de la nouveauté. L'app affiche alors « Bubu a une nouveauté ! ».

## Voir l'app en deux clics
Double-clique sur `Lancer Debout Bubu.command` : l'app s'ouvre dans Chrome.

## La voir comme sur un téléphone (extension Chrome)
1. Dans Chrome, ouvre `chrome://extensions` et active **Mode développeur** en haut à droite.
2. Clique sur **Charger l'extension non empaquetée** et choisis le dossier `outils/extension-chrome`.
3. Lance l'app avec `Lancer Debout Bubu.command`, puis clique sur l'icône de Bubu dans la barre de Chrome.

L'extension n'a aucune permission : elle affiche seulement `http://localhost:8099`.

## Lancer l'app avec Flutter
Flutter 3.38.10 est installé dans `~/dev-tools/flutter` : c'est la dernière version qui marche sur macOS 13 avec un processeur Intel.

    export PATH=~/dev-tools/flutter/bin:$PATH
    flutter build web --no-web-resources-cdn --pwa-strategy=none && node outils/serveur.js   # puis http://localhost:8099
    flutter test                                                          # tous les tests
    flutter build apk --release --target-platform android-arm64           # le fichier Android

Pour l'APK, il faut Java 17 ou 21 : `flutter config --jdk-dir <dossier du JDK>`.

## Où est quoi (comme dans le diagramme de composants)
| Dossier | Rôle |
|---|---|
| `lib/modeles` | Reveil, Evenement, Vacances, Progression, Cadeau... et leurs règles |
| `lib/donnees` | Le dépôt : le seul endroit qui sait où les données sont rangées |
| `lib/logique` | Riverpod : `magasin.dart` (les données), `alarme.dart` (l'alarme en cours) et `paroles.dart` (ce que Bubu dit) |
| `lib/services` | Le contrat `ServiceAlarme`, les sons et la voix |
| `lib/jeux` | Les 10 mini-jeux, leur catalogue et le jeu imposé de chaque jour |
| `lib/ecrans` | Les écrans |
| `lib/widgets` | Bubu animé, le ciel, les boutons |
| `outils/rendus` | Les scripts Blender (images 3D) et Python (sonneries) |

## Ajouter un mini-jeu
Créer une classe qui remplit le contrat `MiniJeu`, puis l'ajouter à la liste de `lib/jeux/catalogue.dart`. L'alarme n'a pas besoin de changer.

## Sons et images
Les quatre sonneries sont calculées par `outils/rendus/sons.py` et les images 3D viennent de nos scripts Blender : rien n'a été téléchargé, donc aucune licence à demander.

## Le backend, en deux morceaux
**1. L'alarme du téléphone** (`android/app/src/main/kotlin/com/ella/debout_bubu/Alarme.kt`). Android garde la liste des 20 prochaines sonneries et des 30 prochains rappels. Il réveille l'app à l'heure, même fermée, sans Internet ou après un redémarrage. Elle ne dépend jamais du serveur.

**2. La sauvegarde en ligne** (`api/sauvegarde.js` et `serveur/`). Elle sert à retrouver ses données sur un autre téléphone. Rien ne part tant que la personne ne l'a pas activée dans les réglages. Pas de compte : un code secret tiré au hasard, dont le serveur ne garde que l'empreinte.

| Adresse | Effet |
|---|---|
| `PUT /api/sauvegarde` | range les données |
| `GET /api/sauvegarde` | les relit |
| `DELETE /api/sauvegarde` | les efface |

Le code voyage dans l'en-tête `Authorization: Bearer BUBU-...`. Sur Vercel, le projet doit être relié à un espace **Blob privé**. Sur l'ordinateur, `outils/serveur.js` écrit dans le dossier `.sauvegardes`.

    node --test serveur/*.test.js   # les tests du serveur

## Publication
- **Site** : Vercel lance `outils/construire-site.sh` à chaque envoi sur `main`.
- **APK Android** : à chaque envoi sur `main`, GitHub Actions (`.github/workflows/apk.yml`) lance les tests, fabrique `debout-bubu.apk` et le range dans les « Releases ».

## Bon à savoir
- La version web sonne seulement si la page est ouverte : un navigateur ne peut pas réveiller un téléphone. Pour un vrai réveil, il faut l'APK.
- L'app passe en mode jour de 3 h à 17 h 59 et en mode nuit de 18 h à 2 h 59, toute seule.
- Les congés de Côte d'Ivoire sont calculés dans `lib/modeles/conges.dart`. Les fêtes musulmanes sont à confirmer chaque année.
