import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../theme.dart';
import 'mini_jeu.dart';
import 'outils.dart';

class ReflexeEclair implements MiniJeu {
  @override final id = 'reflexe';
  @override final nom = 'Réflexe éclair';
  @override final regle = 'Touche dès que c\'est jaune. Jamais quand c\'est rouge !';
  @override Widget demarrer({required surVictoire, required surReaction}) => _Reflexe(surVictoire, surReaction);
}
enum _E { attend, piege, go }
class _Reflexe extends StatefulWidget {
  final VoidCallback gagne; final Reaction reagit;
  const _Reflexe(this.gagne, this.reagit);
  @override State<_Reflexe> createState() => _S();
}
class _S extends State<_Reflexe> {
  static const but = 6, limite = 650;
  final h = Random(), chrono = Stopwatch();
  int points = 0; _E etat = _E.attend; String mot = 'Attends...'; Timer? t;
  @override void initState() { super.initState(); attend('Attends...'); }
  @override void dispose() { t?.cancel(); super.dispose(); }
  void attend(String m) {
    t?.cancel(); setState(() { etat = _E.attend; mot = m; });
    t = Timer(Duration(milliseconds: 900 + h.nextInt(2000)), () {
      if (h.nextDouble() < .35) { setState(() { etat = _E.piege; mot = 'Pas touche !'; }); t = Timer(const Duration(seconds: 1), () => attend('Bien résisté')); return; }
      chrono..reset()..start(); setState(() { etat = _E.go; mot = 'Maintenant !'; });
      t = Timer(const Duration(milliseconds: limite + 600), () => attend('Trop tard, encore'));
    });
  }
  void coup() {
    if (points == but) return;
    t?.cancel();
    if (etat == _E.go) {
      final d = chrono.elapsedMilliseconds;
      if (d > limite) return attend('$d ms, il faut moins de $limite');
      widget.reagit(true); setState(() => points++);
      return points == but ? widget.gagne() : attend('$d ms, bien vu');
    }
    final piege = etat == _E.piege; points = max(0, points - 1);
    widget.reagit(false, piege ? 'C\'était un piège ! Un point en moins.' : 'Trop tôt ! Un point en moins.'); attend(piege ? 'Piégé !' : 'Trop tôt');
  }
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
    Points(points, but),
    Semantics(button: true, label: mot, child: Listener(onPointerDown: (_) => coup(), child: Container(key: ValueKey(etat.name), width: 270, height: 270, alignment: Alignment.center, padding: const EdgeInsets.all(28), decoration: BoxDecoration(shape: BoxShape.circle, color: switch (etat) { _E.go => const Color(0xFFFFD23F), _E.piege => const Color(0xFFD94F4F), _ => context.c.carte }, border: Border.all(color: context.c.trait, width: 6)), child: Text(mot, textAlign: TextAlign.center, style: titre(28, switch (etat) { _E.go => encre, _E.piege => Colors.white, _ => context.c.texte }))))),
  ]);
}
