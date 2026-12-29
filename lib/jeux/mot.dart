import 'dart:async';
import 'package:flutter/material.dart';
import '../theme.dart';
import 'mini_jeu.dart';
import 'outils.dart';

class MotMystere implements MiniJeu {
  @override final id = 'mot';
  @override final nom = 'Mot mystère';
  @override final regle = 'Remets les lettres dans l\'ordre.';
  @override Widget demarrer({required surVictoire, required surReaction}) => _Mot(surVictoire, surReaction);
}
class _Mot extends StatefulWidget {
  final VoidCallback gagne; final Reaction reagit;
  const _Mot(this.gagne, this.reagit);
  @override State<_Mot> createState() => _S();
}
class _S extends State<_Mot> {
  static const mots = [('OREILLER', 'Il te retient le matin'), ('HORLOGE', 'Elle tourne toute la nuit'), ('BONJOUR', 'Premier mot du jour'), ('COUETTE', 'Douce, chaude, dangereuse'), ('MATELAS', 'Il connaît bien ton dos'), ('TARTINE', 'Elle tombe côté beurre'), ('CHAUSSON', 'Il garde les pieds au chaud')];
  late final choix = ([...mots]..shuffle()).take(2).toList();
  int n = 0; List<String> lettres = []; List<int> mis = []; bool? juste; Timer? t;
  String get mot => choix[n].$1;
  @override void initState() { super.initState(); prepare(); }
  @override void dispose() { t?.cancel(); super.dispose(); }
  void prepare() { do { lettres = mot.split('')..shuffle(); } while (lettres.join() == mot); mis = []; juste = null; }
  void pose(int i) {
    if (juste == true || mis.contains(i) || mis.length == mot.length) return;
    setState(() { mis.add(i); juste = mis.length < mot.length ? null : mis.map((k) => lettres[k]).join() == mot; });
    if (juste == false) widget.reagit(false, 'Presque ! Efface et recommence.');
    if (juste == true) { widget.reagit(true); t = Timer(const Duration(milliseconds: 650), () { if (n + 1 == choix.length) { widget.gagne(); } else { setState(() { n++; prepare(); }); } }); }
  }
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Points(n, choix.length), Text(choix[n].$2, textAlign: TextAlign.center, style: titre(22, c.texte)), const SizedBox(height: 20),
      FittedBox(child: Row(key: ValueKey('mot-$mot'), children: [for (var i = 0; i < mot.length; i++) Container(margin: const EdgeInsets.all(3), width: 42, height: 54, alignment: Alignment.center, decoration: BoxDecoration(color: juste == null ? c.carte : juste! ? const Color(0xFFBFE3C4) : const Color(0xFFF7C1C1), borderRadius: BorderRadius.circular(14), border: Border.all(color: c.trait, width: 2)), child: Text(i < mis.length ? lettres[mis[i]] : '', style: titre(26, juste == null ? c.texte : encre)))])),
      const SizedBox(height: 26),
      Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: [for (var i = 0; i < lettres.length; i++) Opacity(opacity: mis.contains(i) ? .25 : 1, child: Material(color: peche, borderRadius: BorderRadius.circular(18), child: InkWell(key: ValueKey('l$i${lettres[i]}'), borderRadius: BorderRadius.circular(18), onTap: () => pose(i), child: SizedBox(width: 62, height: 62, child: Center(child: Text(lettres[i], style: titre(28, encre)))))))]),
      const SizedBox(height: 16),
      TextButton.icon(onPressed: mis.isEmpty || juste == true ? null : () => setState(() { mis.removeLast(); juste = null; }), icon: const Icon(Icons.backspace_rounded), label: const Text('Effacer', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
    ]);
  }
}
