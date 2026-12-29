// Ajouter ou modifier un événement. Le logo 3D se choisit tout seul d'après le titre.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../logique/magasin.dart';
import '../modeles/modeles.dart';
import '../theme.dart';
import '../widgets/kit.dart';

class EditerEvenement extends ConsumerStatefulWidget {
  final Evenement evenement;
  final bool logoChoisi; // on arrive avec un logo déjà touché
  const EditerEvenement(this.evenement, {super.key, this.logoChoisi = false});
  @override
  ConsumerState<EditerEvenement> createState() => _S();
}
class _S extends ConsumerState<EditerEvenement> {
  // Un nouvel événement reprend les derniers temps choisis : le trajet vers l'école ne change pas tous les jours.
  late Evenement e = widget.evenement.id != 0 ? widget.evenement : widget.evenement.copie(minutesPreparation: ref.read(magasinProvider).reglages.preparation, minutesTrajet: ref.read(magasinProvider).reglages.trajet);
  late final titreCtl = TextEditingController(text: e.titre);
  late bool choisiMain = e.id != 0 || widget.logoChoisi;
  bool manque = false;
  @override
  void dispose() { titreCtl.dispose(); super.dispose(); }
  void met(Evenement x) => setState(() => e = x);
  void ecrit(String t) { manque = false; met(e.copie(titre: t, categorie: choisiMain ? null : Categorie.devine(t) ?? Categorie.autre)); }
  Future<void> jour() async { final d = await showDatePicker(context: context, initialDate: e.debut, firstDate: DateTime(2020), lastDate: DateTime(2040)); if (d != null) met(e.copie(debut: DateTime(d.year, d.month, d.day, e.debut.hour, e.debut.minute))); }
  Future<void> heure() async { final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(e.debut), initialEntryMode: TimePickerEntryMode.input, builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true), child: w!)); if (t != null) met(e.copie(debut: DateTime(e.debut.year, e.debut.month, e.debut.day, t.hour, t.minute))); }
  void enregistre() {
    // Un logo choisi suffit : « Voyage » devient le titre.
    if (e.titre.trim().isEmpty && choisiMain && e.categorie != Categorie.autre) e = e.copie(titre: e.categorie.nom);
    if (e.titre.trim().isEmpty) return setState(() => manque = true);
    ref.read(magasinProvider.notifier).enregistrerEvenement(e.copie(titre: e.titre.trim()));
    Navigator.pop(context); message(context, e.avecReveil ? 'C\'est noté. Réveil réglé à ${hhmm(e.heureDeLever())}.' : 'C\'est noté !');
  }
  @override
  Widget build(BuildContext context) {
    final c = context.c, trop = !e.heureDeLever().isAfter(ref.watch(minuteProvider)), date = DateFormat('EEE d MMM', 'fr').format(e.debut);
    Widget quand(String l, String v, IconData i, VoidCallback f) => Expanded(child: Carte(surTouche: f, marge: const EdgeInsets.all(14), child: Row(children: [Icon(i, color: c.accent), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l, style: TextStyle(color: c.doux, fontSize: 14, fontWeight: FontWeight.w600)), FittedBox(child: Text(v, style: titre(19, c.texte)))]))])));
    return PageSimple(nom: e.id == 0 ? 'Nouvel événement' : 'Modifier', bas: Bouton('Enregistrer', enregistre), enfants: [
      Center(child: AnimatedContainer(duration: const Duration(milliseconds: 250), width: 150, height: 150, decoration: BoxDecoration(color: c.ton.nuance(e.categorie.index), borderRadius: BorderRadius.circular(44)), child: Center(child: AnimatedSwitcher(duration: const Duration(milliseconds: 250), transitionBuilder: (w, a) => ScaleTransition(scale: a, child: w), child: KeyedSubtree(key: ValueKey(e.categorie), child: objet(e.categorie.name, 124)))))),
      const SizedBox(height: 18),
      TextField(controller: titreCtl, onChanged: ecrit, maxLength: 40, textCapitalization: TextCapitalization.sentences, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.texte), decoration: InputDecoration(labelText: 'Quoi ?', hintText: 'Ex. : voyage à Bouaké', errorText: manque ? 'Donne-lui un nom' : null, counterText: '', filled: true, fillColor: c.carte, border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide(color: c.trait)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide(color: c.trait)))),
      const Intertitre('Son logo'),
      SizedBox(height: 104, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: Categorie.values.length, separatorBuilder: (_, __) => const SizedBox(width: 10), itemBuilder: (_, i) { final k = Categorie.values[i], on = k == e.categorie; return Semantics(button: true, selected: on, child: GestureDetector(onTap: () { choisiMain = true; met(e.copie(categorie: k)); }, child: Container(width: 92, padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: c.ton.nuance(k.index), borderRadius: BorderRadius.circular(24), border: Border.all(color: on ? c.accent : Colors.transparent, width: 3.5)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [objet(k.name, 56), FittedBox(child: Text(k.nom, style: const TextStyle(color: encre, fontWeight: FontWeight.w800, fontSize: 13)))])))); })),
      const Intertitre('Quand ?'),
      Row(children: [quand('Jour', date, Icons.calendar_month_rounded, jour), const SizedBox(width: 12), quand('Heure', hhmm(e.debut), Icons.schedule_rounded, heure)]),
      const Intertitre('Combien de temps ?'),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final (d, t) in const [(30, '30 min'), (60, '1 h'), (90, '1 h 30'), (120, '2 h'), (180, '3 h')]) Puce(t, e.duree == d, () => met(e.copie(duree: d)))]),
      const Intertitre('Me le rappeler'),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final m in const [1440, 60, 15]) Puce(Rappel(m).texte, e.rappels.any((r) => r.minutesAvant == m), () => met(e.copie(rappels: e.rappels.any((r) => r.minutesAvant == m) ? e.rappels.where((r) => r.minutesAvant != m).toList() : [...e.rappels, Rappel(m)])))]),
      const SizedBox(height: 22),
      Carte(marge: const EdgeInsets.symmetric(horizontal: 18, vertical: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Interrupteur('Me réveiller pour ça', e.avecReveil, (v) => met(e.copie(avecReveil: v)), aide: e.avecReveil ? 'Réveil à ${hhmm(e.heureDeLever())}' : 'Bubu calcule l\'heure'),
        if (e.avecReveil) ...[
          ChoixDuree('Me préparer', e.minutesPreparation, (v) => met(e.copie(minutesPreparation: v)), mini: 15),
          ChoixDuree('Faire le trajet', e.minutesTrajet, (v) => met(e.copie(minutesTrajet: v))),
          Padding(padding: const EdgeInsets.fromLTRB(0, 6, 0, 12), child: Text(trop ? 'Attention : ${hhmm(e.heureDeLever())} est déjà passé, ce réveil ne sonnera pas.' : 'Lever à ${hhmm(e.heureDeLever())}, départ à ${hhmm(e.heureDeDepart())}, sur place à ${hhmm(e.debut)}.', style: TextStyle(color: trop ? (c.nuit ? const Color(0xFFFFB3B3) : const Color(0xFFB23B3B)) : c.doux, fontWeight: FontWeight.w700, fontSize: 14.5))),
        ],
      ])),
      if (e.id != 0) Padding(padding: const EdgeInsets.only(top: 18), child: TextButton.icon(onPressed: () { ref.read(magasinProvider.notifier).supprimerEvenement(e.id); Navigator.pop(context); message(context, 'Événement supprimé'); }, icon: const Icon(Icons.delete_outline_rounded), label: const Text('Supprimer cet événement', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)), style: TextButton.styleFrom(foregroundColor: c.nuit ? const Color(0xFFFFB3B3) : const Color(0xFFB23B3B)))),
    ]);
  }
}
