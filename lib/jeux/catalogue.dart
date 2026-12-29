// La liste des jeux. Pour en ajouter un : écrire sa classe, puis l'ajouter ici.
import 'calcul.dart';
import 'intrus.dart';
import 'labyrinthe.dart';
import 'memory.dart';
import 'mini_jeu.dart';
import 'mot.dart';
import 'ordre.dart';
import 'puzzle.dart';
import 'reflexe.dart';
import 'rythme.dart';
import 'suite.dart';

class CatalogueJeux {
  static final List<MiniJeu> tous = [MemoryFlash(), CalculRapide(), Intrus(), PuzzleExpress(), RefaisLaSuite(), ReflexeEclair(), MotMystere(), DansLOrdre(), Labyrinthe(), RythmeDuMatin()];
  static bool existe(String? id) => tous.any((j) => j.id == id);
  static MiniJeu de(String id) => tous.firstWhere((j) => j.id == id, orElse: () => tous.first);
  /// L'image 3D de chaque jeu.
  static String image(String id) => const {'memory': 'etoile', 'calcul': 'examen', 'intrus': 'lune', 'puzzle': 'anniversaire', 'suite': 'fete', 'reflexe': 'soleil', 'mot': 'cours', 'ordre': 'autre', 'labyrinthe': 'carotte', 'rythme': 'reveil'}[id] ?? 'etoile';

  /// Le jeu d'un jour : celui que tu as choisi, sinon celui que Bubu impose.
  static MiniJeu jeuDuJour(DateTime d, [Map<int, String> choisis = const {}]) => existe(choisis[d.weekday]) ? de(choisis[d.weekday]!) : jeuImpose(d);

  /// Sept jeux différents dans la semaine, et chaque jour change de jeu d'une semaine à l'autre.
  static MiniJeu jeuImpose(DateTime d) {
    final jours = DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000 + 3, semaine = jours ~/ 7; // le 1er janvier 1970 était un jeudi
    return tous[(jours % 7 * 7 + semaine * 3) % tous.length];
  }
  static List<String> autres(String id, int n) => ([for (final j in tous) if (j.id != id) j.id]..shuffle()).take(n).toList();
}
