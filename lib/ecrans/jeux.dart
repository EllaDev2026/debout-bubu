// Mes jeux : un jeu par jour. Tu choisis, ou tu laisses Bubu imposer. Ses choix changent chaque semaine.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../jeux/catalogue.dart';
import '../logique/magasin.dart';
import '../modeles/modeles.dart';
import '../theme.dart';
import '../widgets/kit.dart';

class MesJeux extends ConsumerStatefulWidget {
  const MesJeux({super.key});
  @override
  ConsumerState<MesJeux> createState() => _S();
}
class _S extends ConsumerState<MesJeux> {
  int semaine = 0; // 0 = cette semaine, 1 = la prochaine...
  Future<void> choisit(DateTime d, String? actuel) async {
    final nom = DateFormat('EEEE', 'fr').format(d), mag = ref.read(magasinProvider.notifier);
    final r = await showModalBottomSheet<String>(context: context, isScrollControlled: true, showDragHandle: true, backgroundColor: context.c.carte, constraints: const BoxConstraints(maxWidth: 560), builder: (c) {
      Widget ligne(String id, String image, String t, String aide) { final on = (actuel ?? '') == id; return Semantics(selected: on, child: ListTile(key: ValueKey('choix-$id'), onTap: () => Navigator.pop(c, id), leading: objet(image, 46), title: Text(t, style: titre(18, c.c.texte)), subtitle: Text(aide, style: TextStyle(color: c.c.doux, fontSize: 13.5)), trailing: on ? Icon(Icons.check_circle_rounded, color: c.c.accent) : null)); }
      return DraggableScrollableSheet(expand: false, initialChildSize: .8, maxChildSize: .92, builder: (_, defile) => ListView(controller: defile, padding: const EdgeInsets.only(bottom: 24), children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), child: Text('Le jeu du $nom', style: titre(23, c.c.texte))),
        ligne('', 'anniversaire', 'Laisser Bubu choisir', 'Un jeu surprise, différent chaque semaine'),
        for (final j in CatalogueJeux.tous) ligne(j.id, CatalogueJeux.image(j.id), j.nom, j.regle),
      ]));
    });
    if (r != null) mag.choisirJeu(d.weekday, r.isEmpty ? null : r);
  }
  @override
  Widget build(BuildContext context) {
    final c = context.c, choisis = ref.watch(magasinProvider.select((e) => e.jeuxChoisis)), m = ref.watch(minuteProvider), lundi = plusJours(jourDe(m), 1 - m.weekday + semaine * 7), f = DateFormat('d MMM', 'fr');
    return PageSimple(nom: 'Mes jeux', enfants: [
      Text('Touche un jour pour choisir son jeu. Sinon, c\'est Bubu qui l\'impose, et ça change chaque semaine.', textAlign: TextAlign.center, style: TextStyle(color: c.doux, fontSize: 15.5, fontWeight: FontWeight.w600)),
      const SizedBox(height: 14),
      Row(children: [
        Rond(Icons.chevron_left_rounded, 'Semaine d\'avant', () { if (semaine > 0) setState(() => semaine--); }),
        Expanded(child: Column(children: [Text(semaine == 0 ? 'Cette semaine' : semaine == 1 ? 'La semaine prochaine' : 'Dans $semaine semaines', textAlign: TextAlign.center, style: titre(19, c.texte)), Text('${f.format(lundi)} au ${f.format(plusJours(lundi, 6))}', style: TextStyle(color: c.doux, fontWeight: FontWeight.w700))])),
        Rond(Icons.chevron_right_rounded, 'Semaine d\'après', () => setState(() => semaine++)),
      ]),
      const SizedBox(height: 14),
      for (var i = 0; i < 7; i++) () {
        final d = plusJours(lundi, i), id = choisis[d.weekday], j = CatalogueJeux.jeuDuJour(d, choisis), n = DateFormat('EEEE', 'fr').format(d), auj = memeJour(d, m);
        return Padding(padding: const EdgeInsets.only(bottom: 10), child: DecoratedBox(position: DecorationPosition.foreground, decoration: BoxDecoration(borderRadius: BorderRadius.circular(26), border: auj ? Border.all(color: peche, width: 3) : null), child: Carte(key: ValueKey('jeu-jour${d.weekday}'), rayon: 26, marge: const EdgeInsets.fromLTRB(12, 8, 12, 8), surTouche: () => choisit(d, id), child: Row(children: [
          objet(CatalogueJeux.image(j.id), 52), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(auj ? 'Aujourd\'hui' : n[0].toUpperCase() + n.substring(1), style: TextStyle(color: c.doux, fontWeight: FontWeight.w700, fontSize: 13.5)), Text(j.nom, maxLines: 1, overflow: TextOverflow.ellipsis, style: titre(18.5, c.texte))])),
          Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6), decoration: BoxDecoration(color: id == null ? c.carte2 : peche, borderRadius: BorderRadius.circular(16)), child: Text(id == null ? 'Bubu' : 'Toi', style: TextStyle(color: id == null ? c.texte : encre, fontWeight: FontWeight.w800, fontSize: 13))),
        ]))));
      }(),
      const SizedBox(height: 6),
      Text('Au bout d\'une minute sans gagner, Bubu te propose trois autres jeux.', textAlign: TextAlign.center, style: TextStyle(color: c.doux, fontSize: 14.5)),
    ]);
  }
}
