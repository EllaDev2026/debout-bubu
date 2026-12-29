// Mes événements : on choisit un logo pour en créer un, et on retrouve ceux qui arrivent.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../logique/magasin.dart';
import '../modeles/modeles.dart';
import '../theme.dart';
import '../widgets/kit.dart';
import 'accueil.dart';
import 'evenement.dart';

class MesEvenements extends ConsumerWidget {
  const MesEvenements({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c, m = ref.watch(minuteProvider), l = ref.watch(magasinProvider.select((e) => e.evenements)).where((x) => x.fin.isAfter(m)).toList()..sort((a, b) => a.debut.compareTo(b.debut));
    final demain = plusJours(jourDe(m), 1), marge = MediaQuery.textScalerOf(context).scale(60) - 60;
    return FondCiel(child: SafeArea(bottom: false, child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: ListView(padding: const EdgeInsets.fromLTRB(18, 14, 18, 130), children: [
      Text('Mes événements', style: titre(30, c.texte)),
      Text('Qu\'est-ce que tu prépares ? Touche un logo.', style: TextStyle(color: c.doux, fontSize: 16, fontWeight: FontWeight.w600)),
      const SizedBox(height: 16),
      GridView.builder(shrinkWrap: true, padding: EdgeInsets.zero, physics: const NeverScrollableScrollPhysics(), itemCount: Categorie.values.length, gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: 10, crossAxisSpacing: 10, mainAxisExtent: 100 + marge.clamp(0, 30) * .5), itemBuilder: (_, i) { final k = Categorie.values[i]; return Carte(key: ValueKey('cree-${k.name}'), couleur: c.ton.nuance(k.index), rayon: 24, marge: const EdgeInsets.all(6), surTouche: () => ouvrir(context, EditerEvenement(Evenement(id: 0, titre: '', debut: DateTime(demain.year, demain.month, demain.day, 9), categorie: k), logoChoisi: true)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Expanded(child: objet(k.name, 60)), FittedBox(fit: BoxFit.scaleDown, child: Text(k.nom, style: const TextStyle(color: encre, fontWeight: FontWeight.w800, fontSize: 13.5)))])); }),
      const Intertitre('À venir'),
      if (l.isEmpty) Carte(child: Text('Rien de prévu. Touche un logo pour commencer.', textAlign: TextAlign.center, style: TextStyle(color: c.doux, fontSize: 16))),
      GridView.builder(shrinkWrap: true, padding: EdgeInsets.zero, physics: const NeverScrollableScrollPhysics(), itemCount: l.length, gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: 200 + marge.clamp(0, 80)), itemBuilder: (_, i) => CarteEvenement(l[i], m)),
    ])))));
  }
}

/// Une carte colorée par événement, avec son logo 3D.
class CarteEvenement extends StatelessWidget {
  final Evenement e; final DateTime m;
  const CarteEvenement(this.e, this.m, {super.key});
  @override
  Widget build(BuildContext context) => Carte(couleur: context.c.ton.nuance(e.categorie.index), marge: const EdgeInsets.fromLTRB(12, 8, 12, 12), surTouche: () => ouvrir(context, EditerEvenement(e)), child: Column(children: [
    objet(e.categorie.name, 98), const Spacer(),
    Text(e.titre, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: titre(16, encre, h: 1.05)), const SizedBox(height: 2),
    Text('${quandTexte(e.debut, m)}, ${hhmm(e.debut)}', maxLines: 2, textAlign: TextAlign.center, style: TextStyle(color: encre.withValues(alpha: .78), fontWeight: FontWeight.w700, fontSize: 13)),
  ]));
}
