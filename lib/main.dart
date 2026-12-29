import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'donnees/depot.dart';
import 'ecrans/accueil.dart';
import 'ecrans/agenda.dart';
import 'ecrans/alarme.dart';
import 'ecrans/bienvenue.dart';
import 'ecrans/evenements.dart';
import 'ecrans/maison.dart';
import 'logique/alarme.dart';
import 'logique/magasin.dart';
import 'logique/mise_a_jour.dart';
import 'services/sauvegarde.dart';
import 'theme.dart';
import 'widgets/bubu.dart';
import 'widgets/kit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr');
  final p = await SharedPreferences.getInstance();
  runApp(ProviderScope(overrides: [depotProvider.overrideWithValue(DepotLocal(p))], child: const DeboutBubu()));
}

class DeboutBubu extends ConsumerStatefulWidget {
  const DeboutBubu({super.key});
  @override
  ConsumerState<DeboutBubu> createState() => _S();
}
class _S extends ConsumerState<DeboutBubu> with WidgetsBindingObserver {
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addObserver(this); }
  @override
  void dispose() { WidgetsBinding.instance.removeObserver(this); super.dispose(); }
  @override
  void didChangeDependencies() { super.didChangeDependencies(); Bubu.precharger(context); }
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) { final a = ref.read(alarmeProvider.notifier); if (s == AppLifecycleState.paused) a.refuser(); if (s == AppLifecycleState.resumed) { a.verifie(); ref.read(miseAJourProvider.notifier).verifie(); } }
  /// Le bouton retour d'Android ne ferme pas une alarme : il compte comme un refus.
  @override
  Future<bool> didPopRoute() async {
    final a = ref.read(alarmeProvider);
    if (a == null) return false;
    a.sonne ? ref.read(alarmeProvider.notifier).refuser() : ref.read(alarmeProvider.notifier).terminer();
    return true;
  }
  @override
  Widget build(BuildContext context) {
    ref.watch(sauvegardeProvider); // la sauvegarde en ligne suit chaque changement
    final nuit = ref.watch(nuitProvider), ton = ref.watch(magasinProvider.select((e) => e.reglages.ton)), vue = ref.watch(magasinProvider.select((e) => e.bienvenueVue)), sonne = ref.watch(alarmeProvider.select((a) => a != null));
    return MaterialApp(title: 'Debout Bubu', debugShowCheckedModeBanner: false, theme: themeDe(nuit, ton), locale: const Locale('fr'), supportedLocales: const [Locale('fr')], localizationsDelegates: GlobalMaterialLocalizations.delegates,
        // L'alarme est posée au-dessus de toutes les pages : aucune navigation ne peut la cacher.
        builder: (_, page) => Stack(children: [ExcludeSemantics(excluding: sonne, child: page!), if (sonne) Positioned.fill(child: Overlay(initialEntries: [OverlayEntry(builder: (_) => const Material(child: VueAlarme()))]))]),
        home: vue ? const Coquille() : const Bienvenue());
  }
}

class Coquille extends ConsumerWidget {
  const Coquille({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = ref.watch(ongletProvider), c = context.c;
    return Scaffold(extendBody: true, body: switch (o) { 0 => const Accueil(), 1 => const Agenda(), 2 => const MesEvenements(), _ => const Maison() },
        bottomNavigationBar: SafeArea(minimum: const EdgeInsets.only(bottom: 14), child: Column(mainAxisSize: MainAxisSize.min, children: [if (ref.watch(miseAJourProvider)) const _Nouveau(), Center(heightFactor: 1, child: Container(margin: const EdgeInsets.symmetric(horizontal: 14), constraints: const BoxConstraints(maxWidth: 430), padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: c.carte, borderRadius: BorderRadius.circular(40), boxShadow: const [BoxShadow(color: Color(0x33201030), blurRadius: 24, offset: Offset(0, 8))]), child: Row(children: [
          for (final (i, im, t) in const [(0, 'soleil_nuage', 'Accueil'), (1, 'autre', 'Agenda'), (2, 'anniversaire', 'Événements'), (3, '', 'Bubu')]) Expanded(child: Semantics(button: true, selected: o == i, label: t, excludeSemantics: true, child: GestureDetector(key: ValueKey('onglet$i'), behavior: HitTestBehavior.opaque, onTap: () => ref.read(ongletProvider.notifier).va(i), child: AnimatedContainer(duration: const Duration(milliseconds: 220), height: 62, decoration: BoxDecoration(color: o == i ? (c.nuit ? const Color(0xFF4259B8) : c.ton == Ton.peche ? const Color(0xFFEBD6F1) : c.ton.pale(.45)) : Colors.transparent, borderRadius: BorderRadius.circular(34)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [im.isEmpty ? Image.asset('assets/bubu/repos.webp', height: 36) : objet(im, 36), Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: FittedBox(fit: BoxFit.scaleDown, child: Text(t, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: c.texte))))]))))),
        ])))])));
  }
}

/// Le petit message quand une nouvelle version est en ligne.
class _Nouveau extends ConsumerWidget {
  const _Nouveau();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.read(miseAJourProvider.notifier);
    return Container(margin: const EdgeInsets.fromLTRB(14, 0, 14, 10), constraints: const BoxConstraints(maxWidth: 430), child: Material(color: encre, borderRadius: BorderRadius.circular(28), child: Padding(padding: const EdgeInsets.fromLTRB(18, 6, 6, 6), child: Row(children: [
      const Expanded(child: Text('Bubu a une nouveauté !', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15))),
      TextButton(onPressed: m.installer, style: TextButton.styleFrom(backgroundColor: Colors.white, foregroundColor: encre, minimumSize: const Size(48, 48)), child: const Text('Mettre à jour', style: TextStyle(fontWeight: FontWeight.w800))),
      IconButton(onPressed: m.plusTard, tooltip: 'Plus tard', icon: const Icon(Icons.close_rounded, color: Colors.white)),
    ]))));
  }
}
