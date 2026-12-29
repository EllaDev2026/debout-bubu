// Les fêtes et congés de Côte d'Ivoire, calculés pour n'importe quelle année. Rien à mettre à jour à la main.
import 'modeles.dart';

class Conge {
  final String nom, image;
  final DateTime debut, fin;
  final bool pause; // les réveils répétés se taisent ces jours-là
  final bool aConfirmer; // la date dépend de la lune
  const Conge(this.nom, this.image, this.debut, this.fin, {this.pause = true, this.aConfirmer = false});
  bool contient(DateTime d) => !jourDe(d).isBefore(debut) && !jourDe(d).isAfter(fin);
}

/// Le dimanche de Pâques (méthode de Meeus).
DateTime paques(int a) {
  final b = a % 19, c = a ~/ 100, d = a % 100, e = c ~/ 4, f = c % 4, g = (c + 8) ~/ 25, h = (c - g + 1) ~/ 3, i = (19 * b + c - e - h + 15) % 30, k = d ~/ 4, l = d % 4, m = (32 + 2 * f + 2 * k - i - l) % 7, n = (b + 11 * i + 22 * m) ~/ 451, p = i + m - 7 * n + 114;
  return DateTime(a, p ~/ 31, p % 31 + 1);
}

/// Une date du calendrier musulman, à un jour près : la vraie date est annoncée selon la lune.
DateTime lunaire(int annee, int mois, int jour) {
  final jj = jour + (29.5 * (mois - 1)).ceil() + (annee - 1) * 354 + (3 + 11 * annee) ~/ 30 + 1948439;
  return DateTime(1970, 1, 1 + jj - 2440588);
}

final _cache = <int, List<Conge>>{};
List<Conge> congesDe(int a) => _cache.putIfAbsent(a, () {
  final p = paques(a);
  Conge un(String n, String i, DateTime d, {bool pause = true, bool lune = false}) => Conge(n, i, d, d, pause: pause, aConfirmer: lune);
  final l = [
    un('Saint-Valentin', 'fete', DateTime(a, 2, 14), pause: false),
    un('Journée des droits des femmes', 'fete', DateTime(a, 3, 8), pause: false),
    Conge('Congé de Pâques', 'voyage', plusJours(p, -2), plusJours(p, 1)),
    un('Fête du Travail', 'fete', DateTime(a, 5, 1)),
    un('Ascension', 'fete', plusJours(p, 39)),
    un('Lundi de Pentecôte', 'fete', plusJours(p, 50)),
    un('Fête de l\'Indépendance', 'fete', DateTime(a, 8, 7)),
    un('Assomption', 'fete', DateTime(a, 8, 15)),
    un('Toussaint', 'fete', DateTime(a, 11, 1)),
    un('Journée de la Paix', 'fete', DateTime(a, 11, 15)),
    Conge('Congé de Noël et du Nouvel An', 'anniversaire', DateTime(a, 12, 24), DateTime(a + 1, 1, 2)),
    // Une date incertaine ne coupe jamais un réveil : mieux vaut sonner pour rien que de rater l'école.
    for (final (n, mois, jour) in const [('Fin du Ramadan', 10, 1), ('Tabaski', 12, 10), ('Maouloud', 3, 12)])
      for (var h = a - 580; h <= a - 577; h++)
        if (lunaire(h, mois, jour) case final d when d.year == a) un(n, 'fete', d, pause: false, lune: true),
  ];
  return l..sort((x, y) => x.debut.compareTo(y.debut));
});

/// La fête ou le congé de ce jour, ou null. Un congé qui met en pause passe avant une simple fête.
Conge? congeDu(DateTime d, {bool enPause = false}) {
  final l = [...congesDe(d.year - 1), ...congesDe(d.year)].where((c) => c.contient(d) && (c.pause || !enPause)).toList();
  return l.where((c) => c.pause).firstOrNull ?? l.firstOrNull;
}
/// Ce qui est en cours, puis ce qui arrive.
List<Conge> prochainsConges(DateTime d, int n) => [for (var a = d.year - 1; a <= d.year + 1; a++) ...congesDe(a)].where((c) => !c.fin.isBefore(jourDe(d))).take(n).toList();
