import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../logique/alarme.dart';
import '../logique/magasin.dart';
import '../services/sauvegarde.dart';
import '../theme.dart';
import '../version.dart';
import '../widgets/kit.dart';
import 'accueil.dart';
import 'installer.dart';

class EcranReglages extends ConsumerWidget {
  const EcranReglages({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(magasinProvider.select((e) => e.reglages)), m = ref.read(magasinProvider.notifier), c = context.c;
    return PageSimple(nom: 'Réglages', enfants: [
      if (aInstaller) ...[Bouton(texteInstaller, () => ouvrir(context, const Installer()), icone: Icons.add_to_home_screen_rounded), const SizedBox(height: 14)],
      Carte(child: TextFormField(initialValue: r.prenom, maxLength: 20, onChanged: (v) => m.regler(ref.read(magasinProvider).reglages.copie(prenom: v.trim())), style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: c.texte), decoration: const InputDecoration(labelText: 'Ton prénom', counterText: '', border: InputBorder.none))),
      const Intertitre('La couleur de l\'app'),
      ChoixTon(r.ton, (t) => m.regler(r.copie(ton: t))),
      const SizedBox(height: 10), Text('Elle se voit le jour, de 3 h à 18 h. La nuit, l\'app devient bleue toute seule.', textAlign: TextAlign.center, style: TextStyle(color: c.doux, fontSize: 14.5)),
      const SizedBox(height: 22),
      Carte(marge: const EdgeInsets.symmetric(horizontal: 18, vertical: 8), child: Column(children: [
        Interrupteur('Petits sons', r.sons, (v) => m.regler(r.copie(sons: v)), aide: 'Le réveil, lui, sonne toujours'),
        Interrupteur('Bubu parle', r.voix, (v) => m.regler(r.copie(voix: v)), aide: 'Ses phrases restent affichées dans tous les cas'),
        Interrupteur('Bubu bouge', r.animations, (v) => m.regler(r.copie(animations: v)), aide: 'À couper pour économiser la batterie'),
      ])),
      if (r.voix) ...[
        const Intertitre('Sa voix'),
        Builder(builder: (_) {
          final l = ref.watch(listeVoixProvider);
          final voix = (l.value ?? const <String>[]).take(6).toList();
          if (voix.isEmpty) return Text(l.isLoading ? 'Je cherche les voix de cet appareil…' : 'Aucune voix française trouvée sur cet appareil.', style: TextStyle(color: c.doux, fontSize: 14.5));
          final actuelle = voix.contains(r.nomVoix) ? r.nomVoix : voix.first;
          return Wrap(spacing: 8, runSpacing: 8, children: [for (final v in voix) Puce(v.replaceAll('Google français', 'Google').split(' (').first, v == actuelle, () { m.regler(ref.read(magasinProvider).reglages.copie(nomVoix: v)); ref.read(paroleProvider)('Lève-toi${r.prenom.isEmpty ? '' : ' ${r.prenom}'}, c\'est l\'heure de l\'école.'); })]);
        }),
        const SizedBox(height: 10), Text('Touche une voix pour l\'écouter.', style: TextStyle(color: c.doux, fontSize: 14.5)),
      ],
      const _EnLigne(),
      const SizedBox(height: 22),
      Bouton('Repartir de zéro', () async {
        final ok = await showDialog<bool>(context: context, builder: (d) => AlertDialog(title: const Text('Tout effacer ?'), content: Text('Les réveils, les événements et les carottes seront effacés de ce téléphone. On ne peut pas revenir en arrière.${r.code == null ? '' : ' La copie en ligne, elle, reste : note d\'abord ton code ${r.code}.'}'), actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Annuler')), TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Tout effacer'))]));
        if (ok == true) { m.repartirDeZero(); if (context.mounted) message(context, 'C\'est effacé. On repart ensemble !'); }
      }, plein: false),
      const SizedBox(height: 16), Text('Debout Bubu, version $versionApp', textAlign: TextAlign.center, style: TextStyle(color: c.doux, fontSize: 14.5)),
    ]);
  }
}

/// La sauvegarde en ligne : l'activer, copier son code, retrouver ses données, tout effacer.
class _EnLigne extends ConsumerWidget {
  const _EnLigne();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c, code = ref.watch(magasinProvider.select((e) => e.reglages.code)), envoi = ref.watch(sauvegardeProvider), s = ref.read(sauvegardeProvider.notifier);
    Future<void> essaie(Future<void> Function() f, String bien) async { try { await f(); if (context.mounted) message(context, bien); } on ErreurSauvegarde catch (e) { if (context.mounted) message(context, e.message); } }
    Future<void> retrouver() async {
      final t = await showDialog<String>(context: context, builder: (_) => const _DemandeCode());
      if (t != null) await essaie(() => s.retrouver(t), 'Tes données sont revenues !');
    }
    Widget lien(String t, VoidCallback f) => TextButton(onPressed: f, child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Intertitre('Ma sauvegarde'),
      Carte(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (code == null) ...[
          Text('Garde une copie en ligne pour retrouver tes réveils, tes événements et tes carottes sur un autre téléphone. Pas de compte : juste un code secret.', style: TextStyle(color: c.doux, fontSize: 15)),
          const SizedBox(height: 14), Bouton('Activer la sauvegarde', s.activer),
          Center(child: lien('J\'ai déjà un code', retrouver)),
        ] else ...[
          Text('Ton code secret', style: TextStyle(color: c.doux, fontWeight: FontWeight.w700)),
          FittedBox(fit: BoxFit.scaleDown, child: SelectableText(code, style: titre(22, c.texte))),
          const SizedBox(height: 6), Text(switch (envoi) { Envoi.enCours => 'J\'enregistre…', Envoi.rate => 'Pas encore enregistré : je réessaie tout seul.', Envoi.fait => 'Tout est enregistré.', Envoi.rien => 'La sauvegarde est active.' }, style: TextStyle(color: c.texte, fontWeight: FontWeight.w700)),
          Text('Note ce code. Toute personne qui l\'a peut lire tes données.', style: TextStyle(color: c.doux, fontSize: 14.5)),
          Wrap(children: [
            lien('Copier le code', () async { await Clipboard.setData(ClipboardData(text: code)); if (context.mounted) message(context, 'Code copié'); }),
            lien('J\'ai un autre code', retrouver),
            lien('Effacer la copie en ligne', () => essaie(s.arreter, 'La copie en ligne est effacée.')),
          ]),
        ],
      ])),
    ]);
  }
}
class _DemandeCode extends StatefulWidget {
  const _DemandeCode();
  @override
  State<_DemandeCode> createState() => _DemandeCodeS();
}
class _DemandeCodeS extends State<_DemandeCode> {
  final t = TextEditingController(); bool faux = false;
  @override
  void dispose() { t.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(title: const Text('Ton code secret'), content: Column(mainAxisSize: MainAxisSize.min, children: [
    const Text('Les données de ce téléphone seront remplacées par celles de la sauvegarde.'),
    TextField(key: const ValueKey('champ-code'), controller: t, autofocus: true, autocorrect: false, textCapitalization: TextCapitalization.characters, decoration: InputDecoration(hintText: 'BUBU-XXXX-XXXX-XXXX-XXXX', errorText: faux ? 'Ce code n\'a pas la bonne forme' : null)),
  ]), actions: [
    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
    TextButton(onPressed: () { final c = codePropre(t.text); if (c == null) { setState(() => faux = true); } else { Navigator.pop(context, c); } }, child: const Text('Retrouver')),
  ]);
}
