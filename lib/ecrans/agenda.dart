// Onglet Agenda : vues Jour, Semaine et Mois. Bubu s'y promène d'un événement à l'autre.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../logique/alarme.dart';
import '../logique/magasin.dart';
import '../modeles/conges.dart';
import '../modeles/modeles.dart';
import '../theme.dart';
import '../widgets/bubu.dart';
import '../widgets/kit.dart';
import 'accueil.dart';
import 'evenement.dart';

class Agenda extends ConsumerStatefulWidget {
  const Agenda({super.key});
  @override
  ConsumerState<Agenda> createState() => _S();
}
class _S extends ConsumerState<Agenda> {
  late DateTime jour = jourDe(ref.read(minuteProvider));
  int vue = 1;
  /// Toucher Bubu : il dit l'événement devant lui.
  void raconte(Evenement? x) { final t = x == null ? 'Rien de prévu par ici. Je me promène.' : '${x.titre}, ${quandTexte(x.debut, ref.read(minuteProvider)).toLowerCase()} à ${x.debut.hour} heures${x.debut.minute == 0 ? '' : ' ${x.debut.minute}'}.'; message(context, t); ref.read(paroleProvider)(t); }
  void va(DateTime d) => setState(() => jour = jourDe(d));
  void saute(int s) => va(vue == 2 ? DateTime(jour.year, jour.month + s, 1) : plusJours(jour, vue == 0 ? s : s * 7));
  void ajoute([DateTime? d]) => ouvrir(context, EditerEvenement(Evenement(id: 0, titre: '', debut: d ?? DateTime(jour.year, jour.month, jour.day, 10))));
  @override
  Widget build(BuildContext context) {
    final c = context.c, e = ref.watch(magasinProvider), m = ref.watch(minuteProvider);
    final fond = c.nuit ? c.fond : c.ton == Ton.peche ? const [Color(0xFFB9B3DE), Color(0xFFA49DD0), Color(0xFFC7B4DC)] : [c.ton.pale(.55), c.ton.pale(.75), c.ton.pale(.5)];
    final surFond = c.nuit ? c.texte : const Color(0xFF241A38);
    final nomMois = DateFormat('MMMM yyyy', 'fr').format(jour);
    return AnimatedContainer(duration: const Duration(milliseconds: 500), decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: fond)), child: SafeArea(bottom: false, child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 900), child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 130), children: [
      Row(children: [Expanded(child: Padding(padding: const EdgeInsets.only(left: 6), child: Text('Mon agenda', style: titre(30, surFond)))), FilledButton.icon(onPressed: ajoute, icon: const Icon(Icons.add_rounded), label: const Text('Ajouter', style: TextStyle(fontWeight: FontWeight.w800)), style: FilledButton.styleFrom(backgroundColor: c.nuit ? peche : const Color(0xFF332348), foregroundColor: c.nuit ? encre : Colors.white, minimumSize: const Size(0, 48)))]),
      const SizedBox(height: 14),
      Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: Colors.white.withValues(alpha: c.nuit ? .1 : .3), borderRadius: BorderRadius.circular(28)), child: Row(children: [for (final (i, t) in const [(0, 'Jour'), (1, 'Semaine'), (2, 'Mois')]) Expanded(child: Semantics(button: true, selected: vue == i, child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => setState(() => vue = i), child: AnimatedContainer(duration: const Duration(milliseconds: 200), height: 46, alignment: Alignment.center, decoration: BoxDecoration(color: vue == i ? (c.nuit ? const Color(0xFF4259B8) : const Color(0xFF332348)) : Colors.transparent, borderRadius: BorderRadius.circular(24)), child: Text(t, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: vue == i ? Colors.white : surFond))))))])),
      const SizedBox(height: 14),
      Container(clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: c.nuit ? const Color(0xFF3B4FA8) : c.ton.agenda, borderRadius: BorderRadius.circular(30)), child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(18, 8, 8, 8), child: Row(children: [
          Expanded(child: Text(vue == 0 ? _maj(DateFormat('EEEE d MMMM', 'fr').format(jour)) : _maj(nomMois), style: titre(19, Colors.white))),
          TextButton(onPressed: () => va(m), child: const Text('Aujourd\'hui', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, decoration: TextDecoration.underline, decorationColor: Colors.white))),
          IconButton(tooltip: 'Précédent', onPressed: () => saute(-1), icon: const Icon(Icons.chevron_left_rounded, color: Colors.white)), IconButton(tooltip: 'Suivant', onPressed: () => saute(1), icon: const Icon(Icons.chevron_right_rounded, color: Colors.white)),
        ])),
        if (vue == 2) _Mois(jour, m, e, va, raconte) else Container(decoration: BoxDecoration(color: c.carte, borderRadius: BorderRadius.circular(30)), child: _Grille(premier: vue == 0 ? jour : plusJours(jour, 1 - jour.weekday), nb: vue == 0 ? 1 : 7, e: e, m: m, choisi: jour, surJour: (d) => setState(() { jour = d; vue = 0; }), surVide: ajoute, raconte: raconte)),
      ])),
      if (vue == 2) ...[const SizedBox(height: 16), _Liste(jour, evenementsDu(e.evenements, jour), m, ajoute)],
      const SizedBox(height: 16),
      const _Conges(),
    ])))));
  }
}
String _maj(String s) => s[0].toUpperCase() + s.substring(1);

/// La grille des heures. Un trait marque l'heure actuelle.
class _Grille extends StatefulWidget {
  final DateTime premier, m, choisi; final int nb; final Etat e; final void Function(DateTime) surJour; final void Function(DateTime) surVide; final void Function(Evenement?) raconte;
  const _Grille({required this.premier, required this.nb, required this.e, required this.m, required this.choisi, required this.surJour, required this.surVide, required this.raconte});
  @override
  State<_Grille> createState() => _GrilleS();
}
class _GrilleS extends State<_Grille> {
  static const h = 62.0, debut = 6, fin = 24, marge = 46.0, colonne = 104.0;
  final defile = ScrollController();
  int? devant; // l'événement que Bubu vient de rejoindre
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addPostFrameCallback((_) => _centre()); }
  @override
  void didUpdateWidget(_Grille a) { super.didUpdateWidget(a); if (a.premier != widget.premier || a.nb != widget.nb) WidgetsBinding.instance.addPostFrameCallback((_) => _centre()); }
  void _centre() { if (defile.hasClients) defile.jumpTo(((widget.choisi.weekday - 1) * colonne - 20).clamp(0, defile.position.maxScrollExtent)); }
  @override
  void dispose() { defile.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final c = context.c, w = widget;
    double y(DateTime d) => ((d.hour + d.minute / 60 - debut) * h).clamp(0, (fin - debut) * h).toDouble();
    return LayoutBuilder(builder: (_, b) {
      final large = b.maxWidth - marge, l = w.nb == 1 ? large - 8 : (large / 7 > colonne ? large / 7 : colonne);
      Widget entete(DateTime d) { final on = memeJour(d, w.m); return Semantics(button: true, child: InkWell(onTap: w.nb == 1 ? null : () => w.surJour(d), child: SizedBox(width: l, height: 66, child: FittedBox(fit: BoxFit.scaleDown, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text(deux(d.day), style: titre(21, on ? c.accent : c.texte)), Text(_maj(DateFormat('EEE', 'fr').format(d)), style: TextStyle(color: on ? c.accent : c.doux, fontWeight: FontWeight.w700, fontSize: 13))]))))); }
      Widget bloc(Evenement x) {
        final grand = w.nb == 1, mini = MediaQuery.textScalerOf(context).scale(56.0), haut = ((x.fin.day != x.debut.day ? (fin - debut) * h : y(x.fin)) - y(x.debut)).clamp(mini, 2000.0);
        return Positioned(top: y(x.debut).clamp(0, (fin - debut) * h - mini) + 1, left: 3, right: 3, height: haut - 2, child: _Remarque(devant == x.id, child: Material(color: context.c.ton.nuance(x.categorie.index), borderRadius: BorderRadius.circular(18), clipBehavior: Clip.antiAlias, child: InkWell(onTap: () => ouvrir(context, EditerEvenement(x)), child: Padding(padding: EdgeInsets.fromLTRB(grand ? 14 : 8, 6, 4, 4), child: Stack(children: [
          Positioned(right: 0, bottom: 0, child: objet(x.categorie.name, grand ? 46 : (haut > 80 ? 40 : 28))),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(x.titre, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: encre, fontWeight: FontWeight.w800, fontSize: grand ? 16 : 13)), Text(grand ? '${hhmm(x.debut)} à ${hhmm(x.fin)}' : hhmm(x.debut), style: TextStyle(color: encre.withValues(alpha: .8), fontWeight: FontWeight.w700, fontSize: 12.5))]),
        ]))))));
      }
      final jours = [for (var i = 0; i < w.nb; i++) plusJours(w.premier, i)];
      // Là où Bubu s'arrête : sur chaque événement affiché, ou à l'heure actuelle s'il n'y a rien.
      final arrets = [for (final (i, d) in jours.indexed) for (final x in evenementsDu(w.e.evenements, d)) (i, x)];
      final k = w.nb == 1 ? 84.0 : 62.0;
      final etapes = arrets.isEmpty ? [for (var i = 0; i < 3; i++) Offset(l * (w.nb == 1 ? .3 + .2 * i : (w.choisi.weekday - 1 + i) % 7 + .5), 3 * h)] : [for (final (i, x) in arrets) Offset(l * (i + (w.nb == 1 ? .80 : .72)), y(x.debut).clamp(20, 2000) + 5)];
      bool vu(int i) { if (w.nb == 1 || !defile.hasClients) return true; final g = etapes[i].dx - defile.offset; return g > 20 && g < defile.position.viewportDimension - 10; }
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: marge, child: Column(children: [const SizedBox(height: 66 - 8), for (var i = debut; i < fin; i++) SizedBox(height: h, child: Align(alignment: Alignment.topCenter, child: Text('$i h', style: TextStyle(color: c.doux, fontWeight: FontWeight.w700, fontSize: 12.5))))])),
        Expanded(child: SingleChildScrollView(controller: defile, scrollDirection: Axis.horizontal, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [for (final d in jours) entete(d)]),
          SizedBox(width: l * w.nb, height: (fin - debut) * h, child: Stack(clipBehavior: Clip.none, children: [
            for (var i = 0; i < fin - debut; i++) Positioned(top: i * h, left: 0, right: 0, child: Container(height: 1, color: c.trait)),
            Row(children: [for (final d in jours) GestureDetector(behavior: HitTestBehavior.opaque, onTapUp: (t) => w.surVide(DateTime(d.year, d.month, d.day, debut + t.localPosition.dy ~/ h)), child: Container(width: l, decoration: BoxDecoration(color: w.e.vacances.contient(d) ? peche.withValues(alpha: .12) : null, border: Border(left: BorderSide(color: c.trait.withValues(alpha: .6)))), child: Stack(children: [for (final x in evenementsDu(w.e.evenements, d)) bloc(x)])))]),
            if (jours.any((d) => memeJour(d, w.m)) && w.m.hour >= debut) Positioned(top: y(w.m) - 5, left: 0, right: 0, child: IgnorePointer(child: Row(children: [Container(width: 10, height: 10, decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle)), Expanded(child: Container(height: 2, color: c.accent))]))),
            BubuVoyageur(key: ValueKey('${w.nb}${w.premier}'), etapes: etapes, taille: k, visible: vu, surArrivee: (i) => setState(() => devant = arrets.isEmpty ? null : arrets[i].$2.id), surTouche: (i) => w.raconte(arrets.isEmpty ? null : arrets[i].$2)),
          ])),
        ]))),
      ]);
    });
  }
}

/// L'événement que Bubu montre grossit et brille un instant.
class _Remarque extends StatelessWidget {
  final bool actif; final Widget child;
  const _Remarque(this.actif, {required this.child});
  @override
  Widget build(BuildContext context) => AnimatedScale(scale: actif ? 1.04 : 1, duration: const Duration(milliseconds: 350), curve: Curves.easeOutBack, child: AnimatedContainer(duration: const Duration(milliseconds: 350), foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: actif ? const Color(0xFFE97A1F) : Colors.transparent, width: 2.5)), child: child));
}

class _Mois extends StatelessWidget {
  final DateTime jour, m; final Etat e; final void Function(DateTime) va; final void Function(Evenement?) raconte;
  const _Mois(this.jour, this.m, this.e, this.va, this.raconte);
  @override
  Widget build(BuildContext context) {
    final un = DateTime(jour.year, jour.month, 1), debut = plusJours(un, 1 - un.weekday), lignes = ((un.weekday - 1 + DateTime(jour.year, jour.month + 1, 0).day) / 7).ceil();
    return Padding(padding: const EdgeInsets.fromLTRB(10, 0, 10, 12), child: Column(children: [
      Row(children: [for (final j in const ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim']) Expanded(child: Center(child: Text(j, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13))))]), const SizedBox(height: 6),
      LayoutBuilder(builder: (_, b) {
        // Bubu saute d'un jour avec événement à l'autre.
        final l = b.maxWidth / 7, arrets = [for (var i = 0; i < lignes * 7; i++) if (evenementsDu(e.evenements, plusJours(debut, i)).firstOrNull case final x?) (i, x)];
        final etapes = arrets.isEmpty ? [for (final i in [7, 10, 13]) Offset(l * (i % 7 + .5), 61.0 * (i ~/ 7) + 30)] : [for (final (i, _) in arrets) Offset(l * (i % 7 + .95), 61.0 * (i ~/ 7) + 57)];
        return Stack(clipBehavior: Clip.none, children: [
          Column(children: [for (var s = 0; s < lignes; s++) Row(children: [for (var i = 0; i < 7; i++) Expanded(child: _case(plusJours(debut, s * 7 + i)))])]),
          BubuVoyageur(key: ValueKey(un), etapes: etapes, taille: 44, surArrivee: (_) {}, surTouche: (i) => raconte(arrets.isEmpty ? null : arrets[i].$2)),
        ]);
      }),
    ]));
  }
  Widget _case(DateTime d) {
    final on = memeJour(d, jour), auj = memeJour(d, m), l = evenementsDu(e.evenements, d);
    return Semantics(button: true, selected: on, child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => va(d), child: Container(height: 58, margin: const EdgeInsets.all(1.5), decoration: BoxDecoration(color: on ? peche : e.vacances.contient(d) ? Colors.white.withValues(alpha: .16) : null, borderRadius: BorderRadius.circular(17), border: auj ? Border.all(color: Colors.white, width: 2) : null), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text('${d.day}', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: on ? encre : Colors.white.withValues(alpha: d.month == jour.month ? 1 : .55))), SizedBox(height: 26, child: l.isEmpty ? null : objet(l.first.categorie.name, 26)),
    ]))));
  }
}
class _Liste extends StatelessWidget {
  final DateTime jour, m; final List<Evenement> l; final void Function([DateTime?]) ajoute;
  const _Liste(this.jour, this.l, this.m, this.ajoute);
  @override
  Widget build(BuildContext context) => Carte(marge: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(_maj(DateFormat('EEEE d MMMM', 'fr').format(jour)), style: titre(19, context.c.texte)), const SizedBox(height: 10),
    if (l.isEmpty) Text('Rien de prévu ce jour-là.', style: TextStyle(color: context.c.doux, fontSize: 15.5)),
    for (final e in l) Padding(padding: const EdgeInsets.only(bottom: 8), child: Carte(rayon: 22, couleur: context.c.ton.nuance(e.categorie.index), marge: const EdgeInsets.fromLTRB(8, 4, 16, 4), surTouche: () => ouvrir(context, EditerEvenement(e)), child: Row(children: [objet(e.categorie.name, 58), const SizedBox(width: 10), Expanded(child: Text(e.titre, style: titre(17, encre))), Text(hhmm(e.debut), style: const TextStyle(color: encre, fontWeight: FontWeight.w800, fontSize: 16))]))),
  ]));
}

/// Les congés suivent le calendrier tout seuls. On peut aussi mettre ses propres dates.
class _Conges extends ConsumerWidget {
  const _Conges();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c, v = ref.watch(magasinProvider.select((e) => e.vacances)), m = ref.watch(minuteProvider), regle = ref.read(magasinProvider.notifier).reglerVacances;
    String j(DateTime d) => DateFormat('d MMM', 'fr').format(d);
    String quand(Conge x) => x.contient(m) ? (memeJour(x.fin, m) ? 'Aujourd\'hui' : 'En ce moment, jusqu\'au ${j(x.fin)}') : memeJour(x.debut, x.fin) ? _maj(DateFormat(x.debut.year == m.year ? 'EEEE d MMMM' : 'EEEE d MMMM yyyy', 'fr').format(x.debut)) : 'Du ${j(x.debut)} au ${j(x.fin)}';
    Future<void> dates() async {
      final p = await showDateRangePicker(context: context, firstDate: DateTime(2020), lastDate: DateTime(2040), initialDateRange: v.perso ? DateTimeRange(start: v.debut, end: v.fin) : null);
      if (p != null) regle(Vacances(active: true, debut: p.start, fin: p.end));
    }
    return Carte(marge: const EdgeInsets.fromLTRB(18, 8, 18, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Interrupteur('Congés', v.active, (x) => regle(Vacances(active: x, debut: v.debut, fin: v.fin, perso: v.perso)), aide: v.active ? 'Les réveils répétés se taisent pendant les congés, puis reviennent seuls' : 'Mettre les réveils répétés en pause pendant les congés'),
      if (v.perso) Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text('Mes dates : du ${j(v.debut)} au ${j(v.fin)}', style: titre(17, c.texte)))
      else for (final x in prochainsConges(m, 4)) Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [objet(x.image, 40), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(x.nom, style: TextStyle(color: c.texte, fontWeight: FontWeight.w800, fontSize: 15.5)), Text([quand(x), if (x.aConfirmer) 'date à confirmer', if (!x.pause) 'les réveils sonnent'].join(', '), style: TextStyle(color: c.doux, fontWeight: FontWeight.w600, fontSize: 13.5))]))])),
      Wrap(children: [
        TextButton.icon(onPressed: dates, icon: const Icon(Icons.date_range_rounded), label: Text(v.perso ? 'Changer mes dates' : 'Mettre mes propres dates', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
        if (v.perso) TextButton(onPressed: () => regle(Vacances(active: v.active, debut: v.debut, fin: v.fin, perso: false)), child: const Text('Revenir au calendrier', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
      ]),
    ]));
  }
}
