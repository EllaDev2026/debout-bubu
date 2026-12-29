// Mes réveils : la liste, avec un soleil pour le matin et une lune pour la nuit.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../logique/magasin.dart';
import '../modeles/modeles.dart';
import '../theme.dart';
import '../widgets/kit.dart';
import 'accueil.dart';
import 'reveil.dart';

class MesReveils extends ConsumerWidget {
  const MesReveils({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = ref.watch(magasinProvider), m = ref.watch(minuteProvider), l = [...e.reveils]..sort((a, b) => (a.heure * 60 + a.minute).compareTo(b.heure * 60 + b.minute));
    return PageSimple(nom: 'Mes réveils', bas: Bouton('Ajouter un réveil', () => ouvrir(context, const EditerReveil(Reveil(id: 0))), icone: Icons.add_rounded), enfants: [
      if (l.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 60), child: Column(children: [objet('reveil', 120), const SizedBox(height: 12), Text('Aucun réveil pour l\'instant.', textAlign: TextAlign.center, style: titre(20, context.c.texte))])),
      for (final r in l) Padding(padding: const EdgeInsets.only(bottom: 16), child: PiluleReveil(r, enPause: r.actif && r.jours.isNotEmpty && e.vacances.contient(m))),
    ]);
  }
}

class PiluleReveil extends ConsumerWidget {
  final Reveil r; final bool enPause;
  const PiluleReveil(this.r, {super.key, this.enPause = false});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nuit = r.heure >= 18 || r.heure < 6, on = r.actif;
    final image = nuit ? 'lune' : r.heure < 10 ? 'soleil_nuage' : 'soleil';
    final fond = !on ? [context.c.carte2, context.c.carte2] : nuit ? const [Color(0xFF5B4A8A), Color(0xFF7E62A8)] : context.c.ton == Ton.peche ? const [ciel, Color(0xFFA9CFE0)] : [context.c.ton.pale(.95), context.c.ton.pale(.6)];
    final t = !on ? context.c.doux : nuit ? Colors.white : const Color(0xFF1F2F3F);
    final jours = enPause ? 'En pause, congés' : r.date != null && r.jours.isEmpty ? DateFormat('EEEE d MMMM', 'fr').format(r.date!) : texteJours(r.jours);
    return SizedBox(height: 84, child: Stack(clipBehavior: Clip.none, children: [
      Positioned.fill(left: 22, child: Material(color: Colors.transparent, child: Ink(decoration: BoxDecoration(gradient: LinearGradient(colors: fond), borderRadius: BorderRadius.circular(42)), child: InkWell(borderRadius: BorderRadius.circular(42), onTap: () => ouvrir(context, EditerReveil(r)), child: Padding(padding: const EdgeInsets.only(left: 78, right: 14), child: Row(children: [
        Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(r.texteHeure, style: titre(29, t, h: 1)), Text(r.motif == null || enPause ? jours : '${r.motif == Categorie.cours ? 'École' : r.motif!.nom}, ${jours.toLowerCase()}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: t, fontWeight: FontWeight.w700, fontSize: 14))])),
        Semantics(label: 'Activer le réveil de ${r.texteHeure}', child: Switch(value: on, activeTrackColor: nuit ? peche : context.c.ton == Ton.peche ? const Color(0xFF3F6F8A) : context.c.ton.accent, activeThumbColor: Colors.white, onChanged: (_) => ref.read(magasinProvider.notifier).basculer(r.id))),
      ])))))),
      Positioned(left: -6, top: -5, child: IgnorePointer(child: Opacity(opacity: on ? 1 : .45, child: objet(image, 96)))),
    ]));
  }
}
