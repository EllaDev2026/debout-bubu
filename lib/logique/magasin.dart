// La logique centrale (Riverpod). Les écrans lisent l'état ici et demandent les changements ici.
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../donnees/depot.dart';
import '../modeles/modeles.dart';

final depotProvider = Provider<Depot>((ref) => DepotMemoire());

/// L'heure du téléphone, relue chaque seconde. Remplaçable dans les tests.
final horlogeProvider = Provider<DateTime Function()>((ref) => DateTime.now);
class Tic extends Notifier<DateTime> {
  @override
  DateTime build() {
    final h = ref.watch(horlogeProvider);
    final t = Timer.periodic(const Duration(seconds: 1), (_) => state = h());
    ref.onDispose(t.cancel);
    return h();
  }
}
final ticProvider = NotifierProvider<Tic, DateTime>(Tic.new);
/// Change seulement une fois par minute : évite de redessiner les écrans chaque seconde.
final minuteProvider = Provider<DateTime>((ref) => ref.watch(ticProvider.select((d) => DateTime(d.year, d.month, d.day, d.hour, d.minute))));

@immutable
class Etat {
  final bool bienvenueVue;
  final List<Reveil> reveils;
  final List<Evenement> evenements;
  final Vacances vacances;
  final Reglages reglages;
  final Progression progression;
  final Map<int, String> jeuxChoisis; // jour de la semaine -> jeu. Un jour absent : c'est Bubu qui impose.
  const Etat({required this.bienvenueVue, required this.reveils, required this.evenements, required this.vacances, required this.reglages, required this.progression, this.jeuxChoisis = const {}});
  Etat copie({bool? bienvenueVue, List<Reveil>? reveils, List<Evenement>? evenements, Vacances? vacances, Reglages? reglages, Progression? progression, Map<int, String>? jeuxChoisis}) => Etat(bienvenueVue: bienvenueVue ?? this.bienvenueVue, reveils: reveils ?? this.reveils, evenements: evenements ?? this.evenements, vacances: vacances ?? this.vacances, reglages: reglages ?? this.reglages, progression: progression ?? this.progression, jeuxChoisis: jeuxChoisis ?? this.jeuxChoisis);
  Map<String, dynamic> toJson() => {'b': bienvenueVue, 'r': [for (final x in reveils) x.toJson()], 'e': [for (final x in evenements) x.toJson()], 'v': vacances.toJson(), 'g': reglages.toJson(), 'p': progression.toJson(), 'jx': {for (final x in jeuxChoisis.entries) '${x.key}': x.value}};
  factory Etat.fromJson(Map j) => Etat(bienvenueVue: j['b'], reveils: [for (final x in j['r']) Reveil.fromJson(x)], evenements: [for (final x in j['e']) Evenement.fromJson(x)], vacances: Vacances.fromJson(j['v']), reglages: Reglages.fromJson(j['g']), progression: Progression.fromJson(j['p']), jeuxChoisis: {for (final x in ((j['jx'] ?? const {}) as Map).entries) int.parse(x.key): x.value as String});

  /// Ce qui part en ligne : tout, sauf le code secret lui-même.
  Map<String, dynamic> pourSauvegarde() => copie(reglages: reglages.copie(sansCode: true)).toJson();

  factory Etat.vide(DateTime m) => Etat(bienvenueVue: false, reveils: const [], evenements: const [], vacances: Vacances(active: false, debut: jourDe(m), fin: plusJours(jourDe(m), 14), perso: false), reglages: const Reglages(), progression: const Progression());

  /// Données d'exemple de la phase 4, pour voir l'app remplie. « Repartir de zéro » les efface.
  factory Etat.exemple(DateTime m) {
    DateTime j(int n, int h, [int mn = 0]) => DateTime(m.year, m.month, m.day + n, h, mn);
    return Etat.vide(m).copie(
      reveils: const [Reveil(id: 1, heure: 6, minute: 45, motif: Categorie.cours), Reveil(id: 2, heure: 8, jours: {2, 4}, choixJeu: 'memory', sonnerie: 'boite', actif: false)],
      evenements: [
        Evenement(id: 11, titre: 'Devoir de maths', debut: j(1, 8, 30), duree: 90, categorie: Categorie.devoir, rappels: const [Rappel(1440)]),
        Evenement(id: 12, titre: 'Réunion de groupe', debut: j(1, 17), categorie: Categorie.reunion),
        Evenement(id: 13, titre: 'Dentiste', debut: j(3, 14), duree: 45, categorie: Categorie.sante, rappels: const [Rappel(15)]),
        Evenement(id: 14, titre: 'Voyage en famille', debut: j(5, 9), duree: 180, categorie: Categorie.voyage, rappels: const [Rappel(1440), Rappel(60)]),
        Evenement(id: 15, titre: 'Examen', debut: j(8, 9), duree: 120, categorie: Categorie.examen, rappels: const [Rappel(1440), Rappel(60)]),
      ],
      progression: const Progression(carottes: 12, serie: 6),
    );
  }
}

typedef Prochain = ({Reveil reveil, DateTime quand});

class Magasin extends Notifier<Etat> {
  DateTime _m() => ref.read(horlogeProvider)();
  @override
  Etat build() {
    final d = ref.watch(depotProvider).lire();
    try {
      if (d != null) return Etat.fromJson(d);
    } catch (e) {
      debugPrint('Données illisibles, on repart de l\'exemple : $e');
    }
    return Etat.exemple(_m());
  }
  void _met(Etat e) { state = e; ref.read(depotProvider).ecrire(e.toJson()); }
  int _id() => _m().millisecondsSinceEpoch;

  void finirBienvenue(String prenom) => _met(state.copie(bienvenueVue: true, reglages: state.reglages.copie(prenom: prenom.trim())));
  void enregistrerReveil(Reveil r) {
    final x = r.id == 0 ? r.copie(id: _id()) : r;
    _met(state.copie(reveils: [for (final a in state.reveils) if (a.id != x.id) a, x]));
  }
  void supprimerReveil(int id) => _met(state.copie(reveils: [for (final a in state.reveils) if (a.id != id) a]));
  void basculer(int id) => _met(state.copie(reveils: [for (final a in state.reveils) a.id == id ? a.copie(actif: !a.actif) : a]));

  /// Enregistre l'événement et, si demandé, crée son réveil à l'heure calculée.
  void enregistrerEvenement(Evenement e) {
    final x = e.id == 0 ? e.copie(id: _id()) : e, l = x.heureDeLever();
    _met(state.copie(
      evenements: [for (final a in state.evenements) if (a.id != x.id) a, x],
      reglages: x.avecReveil ? state.reglages.copie(preparation: x.minutesPreparation, trajet: x.minutesTrajet) : null,
      reveils: [for (final a in state.reveils) if (a.evenement != x.id) a, if (x.avecReveil) Reveil(id: x.id + 1, heure: l.hour, minute: l.minute, jours: const {}, date: jourDe(l), evenement: x.id)],
    ));
  }
  void supprimerEvenement(int id) => _met(state.copie(evenements: [for (final a in state.evenements) if (a.id != id) a], reveils: [for (final a in state.reveils) if (a.evenement != id) a]));
  void reglerVacances(Vacances v) => _met(state.copie(vacances: v));
  void regler(Reglages r) => _met(state.copie(reglages: r));
  void porter(Cadeau c) {
    if (c.carottesRequises > state.progression.carottes) return;
    if (c.type == TypeCadeau.couleur) _met(state.copie(progression: state.progression.copie(couleur: c.id)));
    // Toucher l'accessoire déjà porté l'enlève.
    if (c.type == TypeCadeau.accessoire) _met(state.copie(progression: state.progression.copie(accessoire: state.progression.accessoire == c.id ? '' : c.id)));
  }
  /// null : on rend ce jour à Bubu, qui choisit le jeu.
  void choisirJeu(int jourSemaine, String? jeu) => _met(state.copie(jeuxChoisis: {for (final x in state.jeuxChoisis.entries) if (x.key != jourSemaine) x.key: x.value, if (jeu != null) jourSemaine: jeu}));
  /// Remplace tout par une sauvegarde. Rend false, sans rien toucher, si elle est abîmée.
  bool remplacer(Map<String, dynamic> d, String code) {
    try { final e = Etat.fromJson(d); _met(e.copie(bienvenueVue: true, reglages: e.reglages.copie(code: code))); return true; } catch (e) { debugPrint('Sauvegarde illisible : $e'); return false; }
  }
  /// Oublie aussi le code : sinon la copie en ligne serait remplacée par du vide.
  void repartirDeZero() => _met(Etat.vide(_m()).copie(bienvenueVue: true, reglages: state.reglages.copie(sansCode: true)));

  /// Après une victoire : carottes, série de matins, record. Un essai ne rapporte rien, sinon la série serait fausse.
  Victoire enregistrerVictoire(Reveil r, String jeu, int secondes, {required bool essai}) {
    final p = state.progression, rec = p.records[jeu], m = _m();
    if (essai) return Victoire(jeu: jeu, secondes: secondes, ancienRecord: rec, gains: const [], cadeaux: const [], essai: true);
    final deja = p.derniereVictoire != null && memeJour(p.derniereVictoire!, m), serie = deja ? p.serie : p.serie + 1;
    final gains = [('Alarme arrêtée', 2), if (rec != null && secondes < rec) ('Record battu', 1), if (!deja && serie % 7 == 0) ('$serie matins de suite', 3)];
    final c = p.carottes + gains.fold<int>(0, (n, g) => n + g.$2);
    _met(state.copie(
      progression: p.copie(carottes: c, serie: serie, derniereVictoire: m, records: {...p.records, jeu: rec == null || secondes < rec ? secondes : rec}),
      reveils: [for (final a in state.reveils) a.id == r.id && a.jours.isEmpty ? a.copie(actif: false) : a],
    ));
    return Victoire(jeu: jeu, secondes: secondes, ancienRecord: rec, gains: gains, cadeaux: [for (final x in Cadeau.tous) if (x.carottesRequises > p.carottes && x.carottesRequises <= c) x], essai: false);
  }
}
final magasinProvider = NotifierProvider<Magasin, Etat>(Magasin.new);

class Victoire {
  final String jeu;
  final int secondes;
  final int? ancienRecord;
  final List<(String, int)> gains;
  final List<Cadeau> cadeaux;
  final bool essai;
  const Victoire({required this.jeu, required this.secondes, required this.ancienRecord, required this.gains, required this.cadeaux, required this.essai});
}

Prochain? prochainDe(Etat e, DateTime m) {
  Prochain? b;
  for (final r in e.reveils) {
    final t = r.prochaineSonnerie(e.vacances, m);
    if (t != null && (b == null || t.isBefore(b.quand))) b = (reveil: r, quand: t);
  }
  return b;
}
/// Les [n] prochaines sonneries, tous réveils mêlés. Android les garde pour sonner même si l'app n'est pas rouverte.
List<Prochain> prochainesDe(Etat e, DateTime m, int n) {
  final l = <Prochain>[];
  for (final r in e.reveils) { var t = m; for (var i = 0; i < n; i++) { final q = r.prochaineSonnerie(e.vacances, t); if (q == null) break; l.add((reveil: r, quand: q)); t = q; if (r.jours.isEmpty) break; } }
  return (l..sort((a, b) => a.quand.compareTo(b.quand))).take(n).toList();
}
final prochainProvider = Provider<Prochain?>((ref) => prochainDe(ref.watch(magasinProvider), ref.watch(minuteProvider)));

/// Le jour de 3 h à 18 h, la nuit de 18 h à 3 h. C'est automatique, il n'y a rien à régler.
bool estNuit(int heure) => heure >= 18 || heure < 3;
final nuitProvider = Provider<bool>((ref) => estNuit(ref.watch(minuteProvider).hour));
/// Entre midi et 14 h, Bubu mange.
final midiProvider = Provider<bool>((ref) { final h = ref.watch(minuteProvider).hour; return h >= 12 && h < 14 && !ref.watch(nuitProvider); });
List<Evenement> evenementsDu(List<Evenement> l, DateTime j) => l.where((e) => memeJour(e.debut, j)).toList()..sort((a, b) => a.debut.compareTo(b.debut));

class Onglet extends Notifier<int> { @override int build() => 0; void va(int i) => state = i; }
final ongletProvider = NotifierProvider<Onglet, int>(Onglet.new);
