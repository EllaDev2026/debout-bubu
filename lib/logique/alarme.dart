// L'alarme en cours (diagrammes n° 3, 4 et 5). Une seule porte de sortie : gagner().
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../jeux/catalogue.dart';
import '../modeles/modeles.dart';
import '../services/navigateur.dart';
import '../services/service_alarme.dart';
import '../services/sons.dart';
import 'magasin.dart';
import 'paroles.dart';

final sonsProvider = Provider<Sons>((ref) => SonsReels());
final serviceAlarmeProvider = Provider<ServiceAlarme>((ref) { final h = ref.watch(horlogeProvider), s = surAndroid ? ServiceAlarmeAndroid(h) : ServiceAlarmeDansApp(h); ref.onDispose(s.annuler); return s; });

/// Les voix françaises de l'appareil, la plus douce d'abord.
final listeVoixProvider = FutureProvider.autoDispose<List<String>>((ref) => ref.read(sonsProvider).voix());

/// Faire parler Bubu, avec la voix choisie dans les réglages. Ne fait rien si la voix est coupée.
final paroleProvider = Provider<void Function(String)>((ref) => (p) { final r = ref.read(magasinProvider).reglages; if (r.voix) ref.read(sonsProvider).dire(p, voix: r.nomVoix); });

/// Les 20 prochaines sonneries et les 30 prochains rappels, prêts à être confiés au téléphone.
List<Prevu> prevus(Etat e, DateTime m) => [
  for (final p in prochainesDe(e, m, 20)) Prevu(quand: p.quand, id: p.reveil.id, son: fichierSon(p.reveil.sonnerie), titre: 'Debout Bubu', texte: phraseLever(e.reglages.prenom, motifDe(p.reveil, e.evenements, p.quand), 0)),
  ...([for (final x in e.evenements) for (final r in x.rappels) if (x.debut.subtract(Duration(minutes: r.minutesAvant)) case final q when q.isAfter(m)) Prevu(quand: q, id: x.id, rappel: true, titre: x.titre, texte: r.minutesAvant >= 1440 ? 'Demain à ${hhmm(x.debut)}' : 'À ${hhmm(x.debut)}, dans ${texteDuree(r.minutesAvant)}')]..sort((a, b) => a.quand.compareTo(b.quand))).take(30),
];

enum Phase { sonnerie, jeu, bravo }

class AlarmeEnCours {
  final Reveil reveil;
  final Phase phase;
  final int refus, tempsJoue; // tempsJoue : secondes passées sur le jeu actuel
  final String jeu;
  final bool change, essai;
  final Victoire? victoire;
  final Motif motif; // ce que Bubu annonce : l'école, le travail...
  final List<String> propositions; // les autres jeux proposés au bout d'une minute
  const AlarmeEnCours({required this.reveil, required this.jeu, this.phase = Phase.sonnerie, this.refus = 0, this.tempsJoue = 0, this.change = false, this.essai = false, this.victoire, this.motif = const Motif(null), this.propositions = const []});
  bool get sonne => phase != Phase.bravo;
  AlarmeEnCours copie({Phase? phase, int? refus, int? tempsJoue, String? jeu, bool? change, Victoire? victoire, List<String>? propositions}) => AlarmeEnCours(reveil: reveil, essai: essai, motif: motif, propositions: propositions ?? this.propositions, phase: phase ?? this.phase, refus: refus ?? this.refus, tempsJoue: tempsJoue ?? this.tempsJoue, jeu: jeu ?? this.jeu, change: change ?? this.change, victoire: victoire ?? this.victoire);
}

class ControleAlarme extends Notifier<AlarmeEnCours?> {
  static const limite = 60, inactivite = 15; // secondes
  Timer? _seconde;
  int _total = 0, _calme = 0, _tour = 0;
  String get _prenom => ref.read(magasinProvider).reglages.prenom;
  Sons get _s => ref.read(sonsProvider);

  @override
  AlarmeEnCours? build() {
    final service = ref.watch(serviceAlarmeProvider);
    ref.listen(magasinProvider, (a, b) { if (a == null || a.reveils != b.reveils || a.vacances != b.vacances || a.evenements != b.evenements || a.reglages.prenom != b.reglages.prenom) _programme(service); if (a != null && b.reveils.length > a.reveils.length) service.autorisations(); });
    ref.onDispose(() => _seconde?.cancel());
    _programme(service);
    Future(verifie);
    return null;
  }
  void _programme(ServiceAlarme service) {
    final e = ref.read(magasinProvider), m = ref.read(horlogeProvider)(), p = prochainDe(e, m);
    service.programmer(p?.quand, () => p == null ? null : declencher(p.reveil));
    service.prevoir(prevus(e, m));
    // Dans un navigateur, l'écran reste allumé tant qu'un réveil est prévu : une page endormie ne sonne pas.
    garderEcranAllume(p != null, Sonnerie.de(p?.reveil.sonnerie ?? '').fichier);
  }
  /// L'app vient de s'ouvrir ou de revenir : si le téléphone sonne déjà, on montre l'alarme.
  Future<void> verifie() async {
    if (!ref.mounted) return;
    final id = await ref.read(serviceAlarmeProvider).enCours();
    if (id == null || !ref.mounted || state != null) return;
    declencher(ref.read(magasinProvider).reveils.where((r) => r.id == id).firstOrNull ?? Reveil(id: id, jours: const {}));
  }

  void declencher(Reveil r, {bool essai = false}) {
    if (state?.sonne ?? false) return;
    _total = _calme = _tour = 0;
    final e = ref.read(magasinProvider), m = ref.read(horlogeProvider)();
    state = AlarmeEnCours(reveil: r, essai: essai, motif: motifDe(r, e.evenements, m), jeu: CatalogueJeux.existe(r.choixJeu) ? r.choixJeu! : CatalogueJeux.jeuDuJour(m, e.jeuxChoisis).id);
    // Une alarme sonne toujours, même si les petits sons de l'app sont coupés.
    _s.alarme(r.sonnerie, .8);
    _seconde?.cancel();
    _seconde = Timer.periodic(const Duration(seconds: 1), (_) => _bat());
    if (!essai) _reprogrammeApres();
  }
  void _reprogrammeApres() => Future(() { if (ref.mounted) _programme(ref.read(serviceAlarmeProvider)); });

  void _bat() {
    final a = state;
    if (a == null || !a.sonne) return;
    if (a.phase == Phase.sonnerie) { if (_tour++ % 12 == 1) _dire(phrase()); return; }
    _total++; _calme++;
    // Pendant le jeu le son baisse, mais il remonte si plus personne ne touche l'écran.
    if (_calme == inactivite) { _s.volume(1); _dire('Hé, on ne se rendort pas !'); }
    if (a.propositions.isNotEmpty) return;
    if (a.tempsJoue + 1 >= limite) { proposerDAutresJeux(); } else { state = a.copie(tempsJoue: a.tempsJoue + 1); }
  }
  void _dire(String p) => ref.read(paroleProvider)(p);

  String phrase() => phraseLever(_prenom, state?.motif ?? const Motif(null), state?.refus ?? 0);
  void touche() { if (_calme >= inactivite && state?.phase == Phase.jeu) _s.volume(.35); _calme = 0; }
  void jouer() { final a = state; if (a == null || !a.sonne) return; _calme = 0; _s.silence(); _s.volume(.35); state = a.copie(phase: Phase.jeu, change: false); }

  /// Refuser, revenir en arrière ou quitter l'app : l'alarme insiste, elle ne s'arrête pas.
  void refuser() { final a = state; if (a == null || !a.sonne) return; _s.volume(1); state = a.copie(phase: Phase.sonnerie, propositions: const [], refus: a.refus + 1); _tour = 1; _dire(phrase()); }
  /// Trois minutes sans gagner : Bubu propose trois autres jeux. L'alarme continue de sonner.
  void proposerDAutresJeux() { final a = state; if (a == null || !a.sonne) return; state = a.copie(propositions: CatalogueJeux.autres(a.jeu, 3)); _dire('On change de jeu ? Choisis, je t\'attends.'); }
  /// Choisir un des jeux proposés, ou garder le même.
  void choisirJeu(String id) {
    final a = state;
    if (a == null || a.propositions.isEmpty || (id != a.jeu && !a.propositions.contains(id))) return;
    _calme = 0; state = a.copie(jeu: id, tempsJoue: 0, change: id != a.jeu, propositions: const []);
  }

  void gagner() {
    final a = state;
    if (a == null || a.phase != Phase.jeu) return;
    _seconde?.cancel(); _s.arreterAlarme(); _s.effet('bravo');
    state = a.copie(phase: Phase.bravo, victoire: ref.read(magasinProvider.notifier).enregistrerVictoire(a.reveil, a.jeu, _total < 1 ? 1 : _total, essai: a.essai));
    _dire(phraseVictoire(_prenom, a.motif));
  }
  /// Fermer l'écran de victoire. Impossible tant que l'alarme sonne.
  void terminer() { if (state?.phase == Phase.bravo) { _s.silence(); state = null; } }
}
final alarmeProvider = NotifierProvider<ControleAlarme, AlarmeEnCours?>(ControleAlarme.new);
