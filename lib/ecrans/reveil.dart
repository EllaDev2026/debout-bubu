// Régler un réveil : un grand cadran, les jours, le jeu et la sonnerie.
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../jeux/catalogue.dart';
import '../logique/alarme.dart';
import '../logique/magasin.dart';
import '../logique/paroles.dart';
import '../modeles/modeles.dart';
import '../theme.dart';
import '../widgets/kit.dart';
import 'accueil.dart';

class EditerReveil extends ConsumerStatefulWidget {
  final Reveil reveil;
  const EditerReveil(this.reveil, {super.key});
  @override
  ConsumerState<EditerReveil> createState() => _S();
}
class _S extends ConsumerState<EditerReveil> {
  late Reveil r = widget.reveil;
  void met(Reveil x) => setState(() => r = x);
  Future<void> horloge() async {
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: r.heure, minute: r.minute), initialEntryMode: TimePickerEntryMode.input, builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true), child: w!));
    if (t != null) met(r.copie(heure: t.hour, minute: t.minute));
  }
  @override
  Widget build(BuildContext context) {
    final c = context.c, mag = ref.read(magasinProvider.notifier);
    return PageSimple(nom: r.id == 0 ? 'Nouveau réveil' : 'Modifier le réveil', bas: Bouton('Enregistrer', () { mag.enregistrerReveil(r.jours.isNotEmpty ? r.copie(actif: true, sansDate: true) : r.copie(actif: true)); Navigator.pop(context); message(context, 'C\'est réglé pour ${r.texteHeure}'); }), enfants: [
      Center(child: Cadran(heure: r.heure, minute: r.minute, change: (h, m) => met(r.copie(heure: h, minute: m)), touche: horloge)),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Puce('- 5 min', false, () => _decale(-5)), const SizedBox(width: 10), Puce('+ 5 min', false, () => _decale(5)),
      ]),
      const Intertitre('Les jours'),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [for (var i = 1; i <= 7; i++) Flexible(child: Semantics(button: true, selected: r.jours.contains(i), label: const ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'][i - 1], excludeSemantics: true, child: InkResponse(key: ValueKey('jour$i'), onTap: () => met(r.copie(jours: r.jours.contains(i) ? ({...r.jours}..remove(i)) : {...r.jours, i})), child: AnimatedContainer(duration: const Duration(milliseconds: 150), width: 44, height: 44, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, color: r.jours.contains(i) ? c.choix : c.carte2), child: Text('LMMJVSD'[i - 1], style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: r.jours.contains(i) ? encre : c.texte))))))]),
      const SizedBox(height: 10),
      Center(child: Text(r.jours.isEmpty && r.date != null ? DateFormat('EEEE d MMMM', 'fr').format(r.date!) : texteJours(r.jours), style: TextStyle(color: c.doux, fontWeight: FontWeight.w700, fontSize: 15))),
      if (r.evenement == null) ...[
        const Intertitre('Pour quoi tu te lèves ?'),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final (k, t) in const [(null, 'Selon mes événements'), (Categorie.cours, 'École'), (Categorie.travail, 'Travail'), (Categorie.ballon, 'Sport'), (Categorie.examen, 'Examen'), (Categorie.voyage, 'Voyage')]) Puce(t, r.motif == k, () => met(k == null ? r.copie(sansMotif: true) : r.copie(motif: k)))]),
        const SizedBox(height: 10),
        Row(children: [Expanded(child: Text('Bubu dira : « Lève-toi, ${raison(Motif(r.motif))} »', style: TextStyle(color: c.doux, fontSize: 14.5))), Rond(Icons.volume_up_rounded, 'Écouter Bubu', () => ref.read(paroleProvider)(phraseLever(ref.read(magasinProvider).reglages.prenom, Motif(r.motif), 0)))]),
      ],
      const Intertitre('Le jeu pour l\'arrêter'),
      Wrap(spacing: 8, runSpacing: 8, children: [Puce('Le jeu du jour', r.choixJeu == null, () => met(r.copie(jeuDuJour: true))), for (final j in CatalogueJeux.tous) Puce(j.nom, r.choixJeu == j.id, () => met(r.copie(choixJeu: j.id)))]),
      const SizedBox(height: 10),
      Text('Bloqué ? Au bout d\'une minute, Bubu en propose d\'autres.', style: TextStyle(color: c.doux, fontSize: 14.5)),
      const Intertitre('La sonnerie'),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final s in Sonnerie.toutes) Puce(s.nom, r.sonnerie == s.id, () { met(r.copie(sonnerie: s.id)); ref.read(sonsProvider).ecouter(s.id); })]),
      if (r.id != 0) Padding(padding: const EdgeInsets.only(top: 26), child: TextButton.icon(onPressed: () { mag.supprimerReveil(r.id); Navigator.pop(context); message(context, 'Réveil supprimé'); }, icon: const Icon(Icons.delete_outline_rounded), label: const Text('Supprimer ce réveil', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)), style: TextButton.styleFrom(foregroundColor: c.nuit ? const Color(0xFFFFB3B3) : const Color(0xFFB23B3B)))),
    ]);
  }
  void _decale(int n) { final t = (r.heure * 60 + r.minute + n) % 1440; met(r.copie(heure: t ~/ 60, minute: t % 60)); }
}

/// Le tour complet fait 24 heures. On glisse la poignée, ou on touche l'heure pour l'écrire.
class Cadran extends StatelessWidget {
  final int heure, minute;
  final void Function(int, int) change;
  final VoidCallback touche;
  const Cadran({super.key, required this.heure, required this.minute, required this.change, required this.touche});
  static const t = 268.0;
  void _pointe(Offset o) {
    final d = o - const Offset(t / 2, t / 2);
    if (d.distance < 78) return;
    var a = atan2(d.dx, -d.dy); if (a < 0) a += 2 * pi;
    final mn = (a / (2 * pi) * 288).round() % 288 * 5; change(mn ~/ 60, mn % 60);
  }
  @override
  Widget build(BuildContext context) {
    final a = (heure * 60 + minute) / 1440 * 2 * pi, nuit = heure >= 18 || heure < 6;
    return GestureDetector(onPanStart: (e) => _pointe(e.localPosition), onPanUpdate: (e) => _pointe(e.localPosition), onTapUp: (e) => (e.localPosition - const Offset(t / 2, t / 2)).distance < 78 ? touche() : _pointe(e.localPosition), child: SizedBox(width: t, height: t, child: Stack(alignment: Alignment.center, children: [
      Positioned.fill(child: CustomPaint(painter: _Cadran(a, context.c))),
      Transform.translate(offset: Offset(sin(a), -cos(a)) * (t / 2 - 22), child: Container(width: 48, height: 48, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0x44000000), blurRadius: 8)]), child: Center(child: objet(nuit ? 'lune' : 'soleil', 36)))),
      Semantics(button: true, label: 'Écrire l\'heure', child: SizedBox(width: 138, child: GrandeHeure(heure, minute, taille: 48))),
    ])));
  }
}
class _Cadran extends CustomPainter {
  final double a; final Couleurs c;
  _Cadran(this.a, this.c);
  @override
  void paint(Canvas k, Size s) {
    final o = s.center(Offset.zero), r = s.width / 2 - 22, p = Paint()..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    k.drawCircle(o, r, p..strokeWidth = 34..color = c.carte2);
    k.drawArc(Rect.fromCircle(center: o, radius: r), -pi / 2, a, false, p..color = c.nuit ? lavande : c.ton == Ton.peche ? const Color(0xFFD3AADF) : c.choix);
    for (var i = 0; i < 48; i++) { final g = i % 4 == 0, v = Offset(sin(i * pi / 24), -cos(i * pi / 24)); k.drawLine(o + v * (r - 26), o + v * (r - (g ? 36 : 31)), Paint()..strokeWidth = g ? 2.5 : 1.5..strokeCap = StrokeCap.round..color = c.doux.withValues(alpha: g ? .9 : .45)); }
  }
  @override
  bool shouldRepaint(_Cadran o) => o.a != a || o.c != c;
}
