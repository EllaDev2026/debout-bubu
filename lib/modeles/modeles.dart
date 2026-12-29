// Les données de l'app (diagramme de classes n° 2). Aucun écran ici, seulement des règles.
import 'package:flutter/material.dart';
import '../theme.dart' show Ton;
import 'conges.dart';

DateTime jourDe(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime plusJours(DateTime d, int n) => DateTime(d.year, d.month, d.day + n, d.hour, d.minute);
bool memeJour(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
String deux(int n) => n.toString().padLeft(2, '0');
String hhmm(DateTime d) => '${deux(d.hour)}:${deux(d.minute)}';

/// Les congés mettent les réveils répétés en pause. Sans dates perso, ils suivent tout seuls le calendrier.
class Vacances {
  final bool active, perso;
  final DateTime debut, fin; // utilisées seulement avec des dates perso
  const Vacances({required this.active, required this.debut, required this.fin, this.perso = true});
  bool contient(DateTime d) => active && (perso ? !jourDe(d).isBefore(jourDe(debut)) && !jourDe(d).isAfter(jourDe(fin)) : congeDu(d, enPause: true) != null);
  Map<String, dynamic> toJson() => {'active': active, 'perso': perso, 'debut': debut.toIso8601String(), 'fin': fin.toIso8601String()};
  factory Vacances.fromJson(Map j) => Vacances(active: j['active'], perso: j['perso'] ?? false, debut: DateTime.parse(j['debut']), fin: DateTime.parse(j['fin']));
}

class Sonnerie {
  final String id, nom, fichier;
  const Sonnerie(this.id, this.nom, this.fichier);
  static const toutes = [
    Sonnerie('carillon', 'Carillon doux', 'sons/carillon.wav'),
    Sonnerie('boite', 'Boîte à musique', 'sons/boite.wav'),
    Sonnerie('coq', 'Petit coq', 'sons/coq.wav'),
    Sonnerie('arcade', 'Arcade', 'sons/arcade.wav'),
  ];
  static Sonnerie de(String id) => toutes.firstWhere((s) => s.id == id, orElse: () => toutes.first);
}

class Reveil {
  final int id;
  final int heure, minute;
  final Set<int> jours; // 1 = lundi ... 7 = dimanche. Vide = une seule fois.
  final DateTime? date; // utilisée seulement pour un réveil unique
  final String? choixJeu; // null = le jeu du jour
  final String sonnerie;
  final bool actif;
  final int? evenement; // l'événement qui a créé ce réveil
  final Categorie? motif; // pourquoi on se lève : Bubu le dit à voix haute
  const Reveil({required this.id, this.heure = 7, this.minute = 0, this.jours = const {1, 2, 3, 4, 5}, this.date, this.choixJeu, this.sonnerie = 'carillon', this.actif = true, this.evenement, this.motif});

  String get texteHeure => '${deux(heure)}:${deux(minute)}';

  /// Le prochain moment où ce réveil doit sonner, ou null. Les vacances ne mettent en pause que les réveils répétés.
  DateTime? prochaineSonnerie(Vacances vacances, DateTime maintenant) {
    if (!actif) return null;
    if (jours.isEmpty) {
      final j = date ?? maintenant;
      var t = DateTime(j.year, j.month, j.day, heure, minute);
      if (date == null && !t.isAfter(maintenant)) t = plusJours(t, 1);
      return t.isAfter(maintenant) ? t : null;
    }
    for (var n = 0; n < 400; n++) {
      final t = DateTime(maintenant.year, maintenant.month, maintenant.day + n, heure, minute);
      if (t.isAfter(maintenant) && jours.contains(t.weekday) && !vacances.contient(t)) return t;
    }
    return null;
  }

  Reveil copie({int? id, int? heure, int? minute, Set<int>? jours, DateTime? date, bool sansDate = false, String? choixJeu, bool jeuDuJour = false, String? sonnerie, bool? actif, Categorie? motif, bool sansMotif = false}) => Reveil(
      id: id ?? this.id, heure: heure ?? this.heure, minute: minute ?? this.minute, jours: jours ?? this.jours, date: sansDate ? null : date ?? this.date,
      choixJeu: jeuDuJour ? null : choixJeu ?? this.choixJeu, sonnerie: sonnerie ?? this.sonnerie, actif: actif ?? this.actif, evenement: evenement, motif: sansMotif ? null : motif ?? this.motif);
  Map<String, dynamic> toJson() => {'id': id, 'h': heure, 'm': minute, 'j': jours.toList(), 'd': date?.toIso8601String(), 'jeu': choixJeu, 'son': sonnerie, 'on': actif, 'ev': evenement, 'mo': motif?.name};
  factory Reveil.fromJson(Map j) => Reveil(id: j['id'], heure: j['h'], minute: j['m'], jours: {...(j['j'] as List).cast<int>()}, date: j['d'] == null ? null : DateTime.parse(j['d']), choixJeu: j['jeu'], sonnerie: j['son'], actif: j['on'], evenement: j['ev'], motif: Categorie.values.asNameMap()[j['mo']]);
}

/// Le type d'un événement donne son logo 3D et sa couleur.
enum Categorie {
  cours('Cours', Color(0xFFBFDDEA), ['cours', 'classe', 'lecon', 'leçon', 'td', 'tp', 'maths', 'anglais', 'fac', 'ecole', 'école']),
  devoir('Devoir', Color(0xFFFCE0BC), ['devoir', 'exercice', 'rendu', 'dossier', 'reviser', 'réviser', 'revision', 'révision', 'expose', 'exposé']),
  examen('Examen', Color(0xFFDCCBEA), ['examen', 'partiel', 'concours', 'soutenance', 'oral', 'diplome', 'diplôme', 'interro']),
  travail('Travail', Color(0xFFEBD3BE), ['travail', 'bureau', 'stage', 'entretien', 'boulot', 'job']),
  reunion('Réunion', Color(0xFFE6CDF0), ['reunion', 'réunion', 'groupe', 'appel', 'rencontre', 'visio']),
  voyage('Voyage', Color(0xFFF9CFDD), ['voyage', 'avion', 'train', 'vol', 'bus', 'gare', 'aeroport', 'aéroport', 'vacances', 'depart', 'départ']),
  sante('Santé', Color(0xFFFAD0CC), ['dentiste', 'medecin', 'médecin', 'docteur', 'hopital', 'hôpital', 'rdv', 'pharmacie', 'sante', 'santé']),
  ballon('Sport', Color(0xFFFFD9AE), ['sport', 'foot', 'basket', 'match', 'gym', 'course', 'piscine', 'entrainement', 'entraînement']),
  anniversaire('Anniversaire', Color(0xFFFFE3B8), ['anniversaire', 'anniv', 'cadeau']),
  fete('Fête', Color(0xFFD5E6F0), ['fete', 'fête', 'soiree', 'soirée', 'mariage', 'bapteme', 'baptême', 'concert']),
  repas('Repas', Color(0xFFC9E2EC), ['repas', 'restaurant', 'cafe', 'café', 'dejeuner', 'déjeuner', 'diner', 'dîner', 'petit-dej']),
  autre('Autre', Color(0xFFEFE3F5), []);

  final String nom;
  final Color couleur;
  final List<String> mots;
  const Categorie(this.nom, this.couleur, this.mots);
  String get image => 'assets/objets/$name.webp';

  /// Devine le logo d'après le titre : « Voyage à Bouaké » donne la valise.
  static Categorie? devine(String titre) {
    final mots = titre.toLowerCase().split(RegExp(r"[^a-zà-ÿ-]+")).toSet();
    Categorie? r;
    // Les types précis passent avant « Cours », pour que « Devoir de maths » donne bien un devoir.
    for (final c in [...values.skip(1), cours]) {
      if (r == null && c.mots.any(mots.contains)) r = c;
    }
    return r;
  }
}

class Rappel {
  final int minutesAvant;
  const Rappel(this.minutesAvant);
  String get texte => switch (minutesAvant) { 1440 => 'La veille', 60 => '1 h avant', _ => '$minutesAvant min avant' };
}

class Evenement {
  final int id;
  final String titre;
  final DateTime debut;
  final int duree; // minutes, pour dessiner le bloc dans l'agenda
  final int minutesPreparation, minutesTrajet;
  final List<Rappel> rappels;
  final bool avecReveil;
  final Categorie categorie;
  const Evenement({required this.id, required this.titre, required this.debut, this.duree = 60, this.minutesPreparation = 60, this.minutesTrajet = 0, this.rappels = const [Rappel(60)], this.avecReveil = false, this.categorie = Categorie.autre});
  DateTime heureDeDepart() => debut.subtract(Duration(minutes: minutesTrajet));
  DateTime heureDeLever() => heureDeDepart().subtract(Duration(minutes: minutesPreparation));
  DateTime get fin => debut.add(Duration(minutes: duree));
  Evenement copie({int? id, String? titre, DateTime? debut, int? duree, int? minutesPreparation, int? minutesTrajet, List<Rappel>? rappels, bool? avecReveil, Categorie? categorie}) => Evenement(
      id: id ?? this.id, titre: titre ?? this.titre, debut: debut ?? this.debut, duree: duree ?? this.duree, minutesPreparation: minutesPreparation ?? this.minutesPreparation, minutesTrajet: minutesTrajet ?? this.minutesTrajet, rappels: rappels ?? this.rappels, avecReveil: avecReveil ?? this.avecReveil, categorie: categorie ?? this.categorie);
  Map<String, dynamic> toJson() => {'id': id, 't': titre, 'd': debut.toIso8601String(), 'du': duree, 'p': minutesPreparation, 'tj': minutesTrajet, 'r': [for (final r in rappels) r.minutesAvant], 'rev': avecReveil, 'c': categorie.name};
  factory Evenement.fromJson(Map j) => Evenement(id: j['id'], titre: j['t'], debut: DateTime.parse(j['d']), duree: j['du'], minutesPreparation: j['p'], minutesTrajet: j['tj'] ?? 0, rappels: [for (final r in j['r']) Rappel(r)], avecReveil: j['rev'], categorie: Categorie.values.asNameMap()[j['c']] ?? Categorie.autre);
}

class Reglages {
  final String prenom;
  final bool sons, voix, animations;
  final String? nomVoix; // null = la voix la plus douce trouvée sur le téléphone
  final Ton ton; // la couleur de l'app le jour
  final String? code; // le code secret de la sauvegarde en ligne ; null = pas de sauvegarde
  final int preparation, trajet; // les derniers temps choisis, en minutes : proposés au prochain événement
  const Reglages({this.prenom = '', this.sons = true, this.voix = true, this.animations = true, this.nomVoix, this.ton = Ton.peche, this.preparation = 60, this.trajet = 30, this.code});
  Reglages copie({String? prenom, bool? sons, bool? voix, bool? animations, String? nomVoix, Ton? ton, int? preparation, int? trajet, String? code, bool sansCode = false}) => Reglages(code: sansCode ? null : code ?? this.code, prenom: prenom ?? this.prenom, sons: sons ?? this.sons, voix: voix ?? this.voix, animations: animations ?? this.animations, nomVoix: nomVoix ?? this.nomVoix, ton: ton ?? this.ton, preparation: preparation ?? this.preparation, trajet: trajet ?? this.trajet);
  Map<String, dynamic> toJson() => {'n': prenom, 's': sons, 'v': voix, 'a': animations, 'vn': nomVoix, 'ton': ton.name, 'pr': preparation, 'tj': trajet, 'cs': code};
  factory Reglages.fromJson(Map j) => Reglages(prenom: j['n'], sons: j['s'], voix: j['v'], animations: j['a'], nomVoix: j['vn'], ton: Ton.values.asNameMap()[j['ton']] ?? Ton.peche, preparation: j['pr'] ?? 60, trajet: j['tj'] ?? 30, code: j['cs']);
}

enum TypeCadeau { decor, couleur, accessoire }

class Cadeau {
  final String id, nom;
  final TypeCadeau type;
  final int carottesRequises;
  final Color? teinte;
  const Cadeau(this.id, this.nom, this.type, this.carottesRequises, [this.teinte]);
  static const tous = [
    Cadeau('salon', 'Salon', TypeCadeau.decor, 0),
    Cadeau('chambre', 'Chambre', TypeCadeau.decor, 0),
    Cadeau('blanc', 'Blanc', TypeCadeau.couleur, 0, Color(0xFFFFFFFF)),
    Cadeau('noeud', 'Nœud papillon', TypeCadeau.accessoire, 6),
    Cadeau('lunettes', 'Lunettes', TypeCadeau.accessoire, 10),
    Cadeau('caramel', 'Caramel', TypeCadeau.couleur, 15, Color(0xFFF3C795)),
    Cadeau('jardin', 'Jardin', TypeCadeau.decor, 22),
    Cadeau('echarpe', 'Écharpe', TypeCadeau.accessoire, 27),
    Cadeau('lavande', 'Lavande', TypeCadeau.couleur, 33, Color(0xFFDDC2EA)),
    Cadeau('plage', 'Plage', TypeCadeau.decor, 40),
    Cadeau('fete', 'Chapeau de fête', TypeCadeau.accessoire, 47),
    Cadeau('ciel', 'Bleu ciel', TypeCadeau.couleur, 54, Color(0xFFBBDDEE)),
    Cadeau('neige', 'Neige', TypeCadeau.decor, 62),
    Cadeau('menthe', 'Menthe', TypeCadeau.couleur, 70, Color(0xFFC4E8D0)),
    Cadeau('rose', 'Rose', TypeCadeau.couleur, 80, Color(0xFFFBCBD6)),
    Cadeau('couronne', 'Couronne', TypeCadeau.accessoire, 100),
  ];
  static Color teinteDe(String id) => tous.firstWhere((c) => c.id == id, orElse: () => tous[2]).teinte ?? Colors.white;
}

class Progression {
  final int carottes, serie;
  final Map<String, int> records; // jeu -> meilleur temps en secondes
  final DateTime? derniereVictoire;
  final String couleur, accessoire; // ce que porte Bubu ('' = rien)
  const Progression({this.carottes = 0, this.serie = 0, this.records = const {}, this.derniereVictoire, this.couleur = 'blanc', this.accessoire = ''});
  Cadeau? get prochainCadeau => Cadeau.tous.where((c) => c.carottesRequises > carottes).firstOrNull;
  Progression copie({int? carottes, int? serie, Map<String, int>? records, DateTime? derniereVictoire, String? couleur, String? accessoire}) => Progression(carottes: carottes ?? this.carottes, serie: serie ?? this.serie, records: records ?? this.records, derniereVictoire: derniereVictoire ?? this.derniereVictoire, couleur: couleur ?? this.couleur, accessoire: accessoire ?? this.accessoire);
  Map<String, dynamic> toJson() => {'c': carottes, 's': serie, 'r': records, 'v': derniereVictoire?.toIso8601String(), 'co': couleur, 'ac': accessoire};
  factory Progression.fromJson(Map j) => Progression(carottes: j['c'], serie: j['s'], records: (j['r'] as Map).cast<String, int>(), derniereVictoire: j['v'] == null ? null : DateTime.parse(j['v']), couleur: j['co'], accessoire: j['ac'] ?? '');
}

String texteJours(Set<int> j) {
  const n = ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'];
  final l = j.toList()..sort();
  if (l.isEmpty) return 'Une seule fois';
  if (l.length == 7) return 'Tous les jours';
  if (l.join() == '12345') return 'Du lundi au vendredi';
  if (l.join() == '67') return 'Le week-end';
  if (l.length == 1) return 'Tous les ${n[l.first - 1]}s';
  final s = l.map((i) => n[i - 1].substring(0, 3)).join(', ');
  return s[0].toUpperCase() + s.substring(1);
}

String texteDuree(int m) => m < 60 ? '$m min' : m % 60 == 0 ? '${m ~/ 60} h' : '${m ~/ 60} h ${deux(m % 60)}';
