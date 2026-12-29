// Ce que Bubu dit : au lever et après la victoire, selon l'événement du jour.
import '../modeles/modeles.dart';

/// Pourquoi on se lève. Une catégorie vide veut dire : rien de spécial.
class Motif {
  final Categorie? categorie;
  final String? titre;
  const Motif(this.categorie, [this.titre]);
}

/// D'abord l'événement qui a créé le réveil, puis la raison choisie dans le réveil, puis le premier événement du jour.
Motif motifDe(Reveil r, List<Evenement> evenements, DateTime m) {
  final lie = evenements.where((e) => e.id == r.evenement).firstOrNull;
  if (lie != null) return Motif(lie.categorie, lie.titre);
  if (r.motif != null) return Motif(r.motif);
  final jour = evenements.where((e) => memeJour(e.debut, m) && e.fin.isAfter(m)).toList()..sort((a, b) => a.debut.compareTo(b.debut));
  return jour.isEmpty ? const Motif(null) : Motif(jour.first.categorie, jour.first.titre);
}

String raison(Motif m) => switch (m.categorie) {
  Categorie.cours => 'c\'est l\'heure de l\'école',
  Categorie.devoir => 'c\'est l\'heure de ton devoir',
  Categorie.examen => 'c\'est le jour de ton examen',
  Categorie.travail => 'c\'est l\'heure du travail',
  Categorie.reunion => 'c\'est l\'heure de ta réunion',
  Categorie.voyage => 'c\'est l\'heure du voyage',
  Categorie.sante => 'c\'est l\'heure de ton rendez-vous',
  Categorie.ballon => 'c\'est l\'heure du sport',
  Categorie.anniversaire => 'c\'est jour d\'anniversaire',
  Categorie.fete => 'c\'est jour de fête',
  Categorie.repas => 'c\'est l\'heure du repas',
  Categorie.autre when (m.titre ?? '').isNotEmpty => 'c\'est l\'heure : ${m.titre}',
  _ => 'c\'est l\'heure',
};

String phraseLever(String prenom, Motif m, int refus) {
  final n = prenom.isEmpty ? '' : ' $prenom', r = raison(m);
  return switch (refus) {
    0 => 'Lève-toi$n, $r.',
    1 => 'Pas grave, je reste là. Lève-toi, $r.',
    2 => 'Je sais, le lit est doux. Mais $r.',
    _ => 'Allez$n, debout, $r.',
  };
}

String souhait(Motif m) => switch (m.categorie) {
  Categorie.cours => 'Bonne journée à l\'école',
  Categorie.devoir => 'Bon courage pour ton devoir',
  Categorie.examen => 'Je crois en toi pour ton examen',
  Categorie.travail => 'Bonne journée au travail',
  Categorie.reunion => 'Bonne réunion',
  Categorie.voyage => 'Bon voyage',
  Categorie.ballon => 'Bon sport',
  Categorie.anniversaire || Categorie.fete => 'Amuse-toi bien',
  _ => 'Prends soin de toi',
};
/// « Bonne journée Ella. Bon voyage. », sans dire deux fois « Bonne journée ».
String voeu(String prenom, Motif m) {
  final n = prenom.isEmpty ? '' : ' $prenom', s = souhait(m);
  return s.startsWith('Bonne journée') ? '$s$n.' : 'Bonne journée$n. $s.';
}
String phraseVictoire(String prenom, Motif m) => 'Ça y est, tu es réveillé ! ${voeu(prenom, m)}';
