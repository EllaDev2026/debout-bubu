import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/kit.dart';
import 'mini_jeu.dart';
import 'outils.dart';

class RefaisLaSuite implements MiniJeu {
  @override final id = 'suite';
  @override final nom = 'Refais la suite';
  @override final regle = 'Regarde les cases s\'allumer, puis refais pareil.';
  @override Widget demarrer({required surVictoire, required surReaction}) => _Suite(surVictoire, surReaction);
}
class _Suite extends StatefulWidget {
  final VoidCallback gagne; final Reaction reagit;
  const _Suite(this.gagne, this.reagit);
  @override State<_Suite> createState() => SuiteEtat();
}
class SuiteEtat extends State<_Suite> {
  static const tours = 3, images = ['carotte', 'etoile', 'lune', 'soleil'], couleurs = [Color(0xFFF6A9BC), ciel, lavande, peche];
  final h = Random();
  int tour = 0, ou = 0; int? allumee; bool ecoute = false; List<int> suite = []; Timer? t;
  @override void initState() { super.initState(); nouvelle(); }
  @override void dispose() { t?.cancel(); super.dispose(); }
  void nouvelle() { suite = List.generate(3 + tour, (_) => h.nextInt(4)); montre(); }
  /// Allume les cases une par une, puis laisse jouer.
  void montre() {
    ecoute = false; ou = 0; var pas = -2; t?.cancel();
    t = Timer.periodic(const Duration(milliseconds: 330), (x) {
      pas++; if (pas < 0) return;
      if (pas >= suite.length * 2) { x.cancel(); setState(() { allumee = null; ecoute = true; }); return; }
      setState(() => allumee = pas.isEven ? suite[pas ~/ 2] : null);
    });
  }
  void touche(int i) {
    if (!ecoute) return;
    if (i != suite[ou]) { widget.reagit(false, 'Raté ! Regarde encore.'); setState(() { ecoute = false; }); montre(); return; }
    setState(() { allumee = i; ou++; });
    t?.cancel(); t = Timer(const Duration(milliseconds: 180), () => setState(() => allumee = null));
    if (ou < suite.length) return;
    ecoute = false; widget.reagit(true); setState(() => tour++);
    if (tour == tours) { t?.cancel(); widget.gagne(); return; }
    t?.cancel(); t = Timer(const Duration(milliseconds: 500), nouvelle);
  }
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
    Points(tour, tours),
    Text(ecoute ? 'À toi !' : 'Regarde bien...', style: titre(22, context.c.texte)), const SizedBox(height: 14),
    AspectRatio(aspectRatio: 1, child: GridView.count(padding: EdgeInsets.zero, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 2, mainAxisSpacing: 14, crossAxisSpacing: 14, children: [for (var i = 0; i < 4; i++) Semantics(button: true, label: images[i], child: GestureDetector(key: ValueKey('pad$i'), onTap: () => touche(i), child: AnimatedScale(scale: allumee == i ? 1.04 : .96, duration: const Duration(milliseconds: 120), child: AnimatedContainer(duration: const Duration(milliseconds: 120), decoration: BoxDecoration(color: allumee == i ? Color.lerp(couleurs[i], Colors.white, .25) : couleurs[i].withValues(alpha: .45), borderRadius: BorderRadius.circular(38), border: Border.all(color: allumee == i ? Colors.white : Colors.transparent, width: 6)), child: Center(child: objet(images[i], 92))))))])),
  ]);
}
