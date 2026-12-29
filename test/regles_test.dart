import 'package:debout_bubu/jeux/catalogue.dart';
import 'package:debout_bubu/logique/alarme.dart';
import 'package:debout_bubu/ecrans/maison.dart';
import 'package:debout_bubu/logique/magasin.dart';
import 'package:debout_bubu/logique/paroles.dart';
import 'package:debout_bubu/modeles/conges.dart';
import 'package:debout_bubu/modeles/modeles.dart';
import 'package:debout_bubu/services/sauvegarde.dart';
import 'package:debout_bubu/services/sons.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'commun.dart';

final mardi = DateTime(2026, 12, 29, 10);
final sans = Vacances(active: false, debut: mardi, fin: mardi);
void main() {
  setUpAll(prepare);
  test('réveil répété : lendemain, puis saute le week-end', () {
    const r = Reveil(id: 1, heure: 7);
    expect(r.prochaineSonnerie(sans, mardi), DateTime(2026, 12, 30, 7));
    expect(r.prochaineSonnerie(sans, DateTime(2027, 1, 1, 8)), DateTime(2027, 1, 4, 7));
  });
  test('vacances : le répété attend, le réveil daté sonne', () {
    final v = Vacances(active: true, debut: mardi, fin: DateTime(2027, 1, 5));
    expect(const Reveil(id: 1).prochaineSonnerie(v, mardi), DateTime(2027, 1, 6, 7));
    expect(Reveil(id: 2, jours: const {}, date: DateTime(2026, 12, 31)).prochaineSonnerie(v, mardi), DateTime(2026, 12, 31, 7));
  });
  test('Pâques et les fêtes de Côte d\'Ivoire tombent aux bonnes dates', () {
    expect([for (final a in [2024, 2025, 2026, 2027, 2028]) paques(a)], [DateTime(2024, 3, 31), DateTime(2025, 4, 20), DateTime(2026, 4, 5), DateTime(2027, 3, 28), DateTime(2028, 4, 16)]);
    String? n(int a, int m, int j) => congeDu(DateTime(a, m, j))?.nom;
    expect([n(2026, 12, 29), n(2027, 1, 1), n(2027, 1, 3), n(2027, 2, 14), n(2027, 3, 29), n(2027, 5, 1), n(2027, 8, 7), n(2027, 11, 15)], ['Congé de Noël et du Nouvel An', 'Congé de Noël et du Nouvel An', null, 'Saint-Valentin', 'Congé de Pâques', 'Fête du Travail', 'Fête de l\'Indépendance', 'Journée de la Paix']);
    // Dates connues, à un jour près : fin du Ramadan 30/03/2025 et 20/03/2026, Tabaski 06/06/2025 et 27/05/2026.
    for (final (h, m, d) in [(1446, 10, DateTime(2025, 3, 30)), (1447, 10, DateTime(2026, 3, 20))]) { expect(lunaire(h, m, 1).difference(d).inDays.abs() <= 1, true); }
    for (final (h, d) in [(1446, DateTime(2025, 6, 6)), (1447, DateTime(2026, 5, 27))]) { expect(lunaire(h, 12, 10).difference(d).inDays.abs() <= 1, true); }
  });
  test('congés automatiques : le réveil répété saute les congés, pas la Saint-Valentin ni une date à confirmer', () {
    final v = Vacances(active: true, debut: mardi, fin: mardi, perso: false);
    expect(const Reveil(id: 1).prochaineSonnerie(v, mardi), DateTime(2027, 1, 4, 7)); expect(v.contient(DateTime(2027, 2, 14)), false);
    for (final c in congesDe(2027).where((c) => c.aConfirmer)) { expect(c.pause, false); }
    expect(Vacances(active: false, debut: mardi, fin: mardi, perso: false).contient(mardi), false);
  });
  test('le trajet avance le réveil, et le temps choisi est retenu', () {
    final b = Banc(mardi); b.mag.enregistrerEvenement(Evenement(id: 501, titre: 'Devoir', debut: DateTime(2026, 12, 30, 9), avecReveil: true, minutesPreparation: 60, minutesTrajet: 105));
    expect(b.etat.reveils.last.texteHeure, '06:15'); expect((b.etat.reglages.preparation, b.etat.reglages.trajet), (60, 105)); expect(Etat.fromJson(b.etat.toJson()).evenements.last.minutesTrajet, 105); expect([texteDuree(45), texteDuree(60), texteDuree(105)], ['45 min', '1 h', '1 h 45']);
  });
  test('sauvegarde : envoyée sans le code, relue ailleurs, réessayée après une panne, effacée', () => fakeAsync((a) {
    final b = Banc(mardi), s = b.conteneur.read(sauvegardeProvider.notifier); a.elapse(const Duration(minutes: 1)); expect(b.coffre.envois, 0, reason: 'rien ne part sans accord');
    b.coffre.panne = true; s.activer(); a.flushMicrotasks(); final code = b.etat.reglages.code!; expect(codePropre(code), code); expect(b.conteneur.read(sauvegardeProvider), Envoi.rate);
    b.coffre.panne = false; a.elapse(const Duration(minutes: 3)); expect(b.conteneur.read(sauvegardeProvider), Envoi.fait); expect(b.coffre.contenu[code].toString().contains(code), false);
    b.mag.basculer(1); a.elapse(const Duration(seconds: 5));
    final n = Banc(mardi); n.coffre.contenu.addAll(b.coffre.contenu); n.conteneur.read(sauvegardeProvider.notifier).retrouver(code); a.flushMicrotasks(); expect(n.etat.reveils.firstWhere((r) => r.id == 1).actif, false); expect(n.etat.reglages.code, code);
    s.arreter(); a.flushMicrotasks(); expect(b.coffre.contenu, isEmpty); expect(b.etat.reglages.code, null); a.elapse(const Duration(minutes: 5)); expect(b.coffre.contenu, isEmpty); b.conteneur.dispose(); n.conteneur.dispose();
  }));
  test('une sauvegarde abîmée ou absente ne touche pas au téléphone', () async {
    final b = Banc(mardi), avant = b.etat.toJson().toString(), s = b.conteneur.read(sauvegardeProvider.notifier), code = nouveauCode();
    await expectLater(s.retrouver(code), throwsA(isA<ErreurSauvegarde>())); b.coffre.contenu[code] = {'r': 'faux'}; await expectLater(s.retrouver(code), throwsA(isA<ErreurSauvegarde>())); expect(b.etat.toJson().toString(), avant); b.conteneur.dispose();
    expect(codePropre(' ${code.toLowerCase().replaceAll('-', ' ')} '), code); expect(codePropre('BUBU-1234'), null);
  });
  test('Android reçoit les sonneries et les rappels à venir', () {
    final b = Banc(mardi); b.ctl; final l = b.service.liste, son = l.where((p) => !p.rappel).toList(), rap = l.where((p) => p.rappel).toList();
    expect(son.length, 20); expect(son.first.quand, DateTime(2026, 12, 30, 6, 45)); expect(son.first.texte, 'Lève-toi, c\'est l\'heure de l\'école.'); expect(son.first.son, 'flutter_assets/assets/sons/carillon.wav');
    expect(rap.every((p) => p.quand.isAfter(mardi)), true); expect(rap.where((p) => p.titre == 'Dentiste').single.quand, DateTime(2027, 1, 1, 13, 45)); b.conteneur.dispose();
  });
  test('si le téléphone sonne déjà quand l\'app s\'ouvre, l\'alarme s\'affiche', () => fakeAsync((a) { final b = Banc(mardi); b.service.sonneDeja = 1; b.ctl; a.elapse(const Duration(seconds: 1)); expect(b.alarme!.reveil.id, 1); expect(b.alarme!.sonne, true); b.conteneur.dispose(); }));
  test('réveil unique : demain si l\'heure est passée, jamais si coupé', () {
    expect(const Reveil(id: 1, heure: 9, jours: {}).prochaineSonnerie(sans, mardi), DateTime(2026, 12, 30, 9));
    expect(const Reveil(id: 1, actif: false).prochaineSonnerie(sans, mardi), null);
    expect(Reveil(id: 1, jours: const {}, date: DateTime(2026, 12, 1)).prochaineSonnerie(sans, mardi), null);
  });
  test('dix jeux, sept différents par semaine, et la place change chaque semaine', () {
    expect(CatalogueJeux.tous.map((j) => j.id).toSet().length, 10); final lundi = DateTime(2026, 12, 28), vus = <String>{};
    for (var s = 0; s < 30; s++) {
      final l = [for (var i = 0; i < 7; i++) CatalogueJeux.jeuDuJour(plusJours(lundi, s * 7 + i)).id], apres = [for (var i = 0; i < 7; i++) CatalogueJeux.jeuDuJour(plusJours(lundi, s * 7 + 7 + i)).id];
      expect(l.toSet().length, 7); vus.addAll(l); for (var i = 0; i < 7; i++) { expect(l[i] == apres[i], false); }
    }
    expect(vus.length, 10);
  });
  test('un jeu choisi pour un jour revient chaque semaine, puis se rend à Bubu', () => fakeAsync((a) {
    final b = Banc(mardi); b.mag.choisirJeu(DateTime.tuesday, 'suite'); b.ctl.declencher(const Reveil(id: 9)); expect(b.alarme!.jeu, 'suite');
    expect(CatalogueJeux.jeuDuJour(plusJours(mardi, 7), b.etat.jeuxChoisis).id, 'suite'); expect(Etat.fromJson(b.etat.toJson()).jeuxChoisis, {2: 'suite'});
    b.mag.choisirJeu(DateTime.tuesday, null); expect(b.etat.jeuxChoisis, isEmpty); b.conteneur.dispose();
  }));
  test('Bubu parle selon l\'événement : lié, puis raison du réveil, puis agenda du jour', () {
    final ecole = Evenement(id: 5, titre: 'Maths', debut: DateTime(2026, 12, 29, 14), categorie: Categorie.cours);
    expect(phraseLever('Ella', motifDe(const Reveil(id: 1), [ecole], mardi), 0), 'Lève-toi Ella, c\'est l\'heure de l\'école.');
    expect(phraseLever('Ella', motifDe(const Reveil(id: 1, motif: Categorie.travail), [ecole], mardi), 0), 'Lève-toi Ella, c\'est l\'heure du travail.');
    expect(raison(motifDe(const Reveil(id: 1, evenement: 5, motif: Categorie.travail), [ecole], mardi)), contains('école')); expect(raison(motifDe(const Reveil(id: 1), [], mardi)), 'c\'est l\'heure');
  });
  test('il parle au réveil et après la victoire, et se tait si la voix est coupée', () => fakeAsync((a) {
    final b = Banc(mardi); b.ctl.declencher(const Reveil(id: 9, motif: Categorie.cours)); a.elapse(const Duration(seconds: 3)); expect(b.sons.paroles.last, contains('c\'est l\'heure de l\'école'));
    b.ctl.jouer(); b.ctl.gagner(); expect(b.sons.paroles.last, allOf(contains('tu es réveillé'), contains('Bonne journée'))); b.ctl.terminer();
    b.mag.regler(b.etat.reglages.copie(voix: false)); final n = b.sons.paroles.length; b.ctl.declencher(const Reveil(id: 9)); a.elapse(const Duration(seconds: 30)); expect(b.sons.paroles.length, n); expect(b.alarme!.sonne, true); b.conteneur.dispose();
  }));
  test('voix : françaises et douces d\'abord, jamais les voix graves', () => expect(trieVoix([('Thomas', 'fr-FR'), ('Zoé', 'fr-FR'), ('Google français', 'fr-FR'), ('Samantha', 'en-US'), ('Amélie', 'fr-CA')]), ['Amélie', 'Google français', 'Zoé']));
  test('la pièce de Bubu suit la journée', () {
    expect(pieceDuMoment(nuit: true, heure: 22, carottes: 99), 'chambre'); expect(pieceDuMoment(nuit: false, heure: 12, carottes: 99), 'salon');
    expect(pieceDuMoment(nuit: false, heure: 15, carottes: 12), 'salon'); expect(pieceDuMoment(nuit: false, heure: 15, carottes: 22), 'jardin');
  });
  test('les données de la première version s\'ouvrent encore', () {
    final j = Banc(mardi).etat.toJson()..remove('jx'); (j['p'] as Map)..remove('ac')..['de'] = 'salon'; (j['g'] as Map)..remove('vn')..remove('ton')..remove('pr')..remove('tj')..['am'] = 'nuit'; (j['v'] as Map).remove('perso'); for (final r in j['r'] as List) { (r as Map).remove('mo'); }
    final e = Etat.fromJson(j); expect((e.progression.carottes, e.progression.accessoire, e.jeuxChoisis.length, e.reveils.length), (12, '', 0, 2));
  });
  test('un accessoire se porte, s\'enlève, et reste fermé sans assez de carottes', () {
    final b = Banc(mardi); Cadeau c(String id) => Cadeau.tous.firstWhere((x) => x.id == id);
    b.mag.porter(c('noeud')); expect(b.etat.progression.accessoire, 'noeud'); b.mag.porter(c('noeud')); expect(b.etat.progression.accessoire, ''); b.mag.porter(c('couronne')); expect(b.etat.progression.accessoire, '');
  });
  test('logo deviné d\'après le titre', () {
    expect(Categorie.devine('Voyage à Bouaké'), Categorie.voyage); expect(Categorie.devine('Devoir de maths'), Categorie.devoir);
    expect(Categorie.devine('Oral d\'anglais'), Categorie.examen); expect(Categorie.devine('Cours de maths'), Categorie.cours); expect(Categorie.devine('Truc'), null);
  });
  test('un événement crée, déplace et supprime son réveil', () {
    final b = Banc(mardi); final e = Evenement(id: 500, titre: 'Oral', debut: DateTime(2026, 12, 31, 0, 30), avecReveil: true);
    b.mag.enregistrerEvenement(e); var r = b.etat.reveils.where((r) => r.evenement == 500).single;
    expect((r.texteHeure, r.date), ('23:30', DateTime(2026, 12, 30)));
    b.mag.enregistrerEvenement(e.copie(minutesPreparation: 30)); r = b.etat.reveils.where((r) => r.evenement == 500).single; expect(r.texteHeure, '00:00');
    b.mag.supprimerEvenement(500); expect(b.etat.reveils.any((r) => r.evenement == 500), false);
  });
  test('les données survivent à une relecture', () { final b = Banc(mardi); expect(Etat.fromJson(b.etat.toJson()).toJson(), b.etat.toJson()); });
  test('refuser n\'arrête pas l\'alarme, seule une partie gagnée l\'arrête', () => fakeAsync((a) {
    final b = Banc(mardi); b.ctl; expect(b.service.quand, DateTime(2026, 12, 30, 6, 45));
    b.heure = DateTime(2026, 12, 30, 6, 45); b.service.sonner!(); expect(b.alarme!.sonne, true);
    b.ctl.gagner(); expect(b.alarme!.sonne, true, reason: 'gagner() ne marche pas hors d\'un jeu');
    b.ctl.terminer(); expect(b.alarme, isNotNull); b.ctl.refuser(); b.ctl.jouer(); b.ctl.refuser(); expect((b.alarme!.refus, b.alarme!.phase), (2, Phase.sonnerie));
    expect(b.sons.journal.contains('arret'), false); b.ctl.jouer(); a.elapse(const Duration(seconds: 20)); b.ctl.gagner();
    expect(b.sons.journal.last, 'arret'); expect(b.alarme!.phase, Phase.bravo); expect((b.etat.progression.serie, b.etat.progression.carottes), (7, 17));
    b.ctl.terminer(); expect(b.alarme, null); expect(b.service.quand, DateTime(2026, 12, 31, 6, 45)); b.conteneur.dispose();
  }));
  test('après 3 minutes sans gagner, Bubu propose trois autres jeux, et ça sonne toujours', () => fakeAsync((a) {
    final b = Banc(mardi); b.ctl.declencher(const Reveil(id: 9, choixJeu: 'memory')); b.ctl.jouer(); a.elapse(const Duration(seconds: 179)); expect(b.alarme!.jeu, 'memory');
    a.elapse(const Duration(seconds: 2)); expect(b.alarme!.jeu, 'memory'); final p = b.alarme!.propositions; expect(p.toSet().length, 3); expect(p.contains('memory'), false); a.elapse(const Duration(minutes: 5)); expect(b.alarme!.propositions, p);
    b.ctl.choisirJeu(p[1]); expect((b.alarme!.jeu, b.alarme!.tempsJoue, b.alarme!.propositions.length), (p[1], 0, 0)); a.elapse(const Duration(seconds: 181)); b.ctl.choisirJeu(p[1]); expect(b.alarme!.jeu, p[1]); expect(b.sons.journal.contains('arret'), false); expect(b.sons.journal.contains('volume 1.0'), true); b.conteneur.dispose();
  }));
  test('un réveil unique se désactive après la victoire, un essai ne rapporte rien', () => fakeAsync((a) {
    final b = Banc(mardi); b.mag.enregistrerReveil(const Reveil(id: 77, jours: {})); b.ctl.declencher(b.etat.reveils.last, essai: true); b.ctl.jouer(); b.ctl.gagner(); expect(b.etat.progression.carottes, 12); b.ctl.terminer();
    b.ctl.declencher(b.etat.reveils.last); b.ctl.jouer(); b.ctl.gagner(); expect(b.etat.reveils.last.actif, false); b.conteneur.dispose();
  }));
}
