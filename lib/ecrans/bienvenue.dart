import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../logique/magasin.dart';
import '../theme.dart';
import '../widgets/bubu.dart';
import '../widgets/kit.dart';
import 'accueil.dart';
import 'installer.dart';

class Bienvenue extends ConsumerStatefulWidget {
  const Bienvenue({super.key});
  @override
  ConsumerState<Bienvenue> createState() => _S();
}
class _S extends ConsumerState<Bienvenue> {
  final prenom = TextEditingController();
  @override
  void dispose() { prenom.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(body: FondCiel(child: SafeArea(child: LayoutBuilder(builder: (_, b) => SingleChildScrollView(child: ConstrainedBox(constraints: BoxConstraints(minHeight: b.maxHeight, minWidth: b.maxWidth), child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Column(children: [Text('Debout Bubu', textAlign: TextAlign.center, style: titre(44, c.texte)), const SizedBox(height: 6), Text('Pour couper le réveil, il faut jouer.', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.doux))]),
      const Padding(padding: EdgeInsets.symmetric(vertical: 28), child: Astres(child: BulleDeBubu(taille: 290, child: Bubu(humeur: Humeur.content, hauteur: 272)))),
      ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: Column(children: [
        if (aInstaller) ...[Bouton(texteInstaller, () => ouvrir(context, const Installer()), icone: Icons.add_to_home_screen_rounded), const SizedBox(height: 8), Text('Ou essaie-le tout de suite ici :', style: TextStyle(fontWeight: FontWeight.w700, color: c.doux)), const SizedBox(height: 10)],
        TextField(controller: prenom, maxLength: 20, textAlign: TextAlign.center, textCapitalization: TextCapitalization.words, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: c.texte), decoration: InputDecoration(hintText: 'Ton prénom', counterText: '', filled: true, fillColor: c.carte, border: OutlineInputBorder(borderRadius: BorderRadius.circular(29), borderSide: BorderSide(color: c.trait)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(29), borderSide: BorderSide(color: c.trait)))),
        const SizedBox(height: 14), Text('Ta couleur préférée', style: TextStyle(fontWeight: FontWeight.w700, color: c.doux)), const SizedBox(height: 8),
        ChoixTon(ref.watch(magasinProvider.select((e) => e.reglages.ton)), (t) { final m = ref.read(magasinProvider.notifier); m.regler(ref.read(magasinProvider).reglages.copie(ton: t)); }),
        const SizedBox(height: 14), Bouton('Commencer', () => ref.read(magasinProvider.notifier).finirBienvenue(prenom.text)),
      ])),
    ]))))))));
  }
}
