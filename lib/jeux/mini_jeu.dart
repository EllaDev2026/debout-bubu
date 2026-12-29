import 'package:flutter/widgets.dart';

/// Bubu réagit pendant le jeu : bien = true ou false, avec une phrase facultative.
typedef Reaction = void Function(bool bien, [String? phrase]);

/// Le contrat de tous les jeux. L'alarme ne connaît que lui (diagramme n° 3).
/// demarrer() donne la zone de jeu. Quand Flutter la retire de l'écran, son dispose() l'arrête.
abstract class MiniJeu {
  String get id;
  String get nom;
  String get regle;
  Widget demarrer({required VoidCallback surVictoire, required Reaction surReaction});
}
