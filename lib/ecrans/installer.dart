// Installer Bubu : les gestes à faire sur iPhone, et le fichier à télécharger sur Android.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../logique/mise_a_jour.dart';
import '../services/navigateur.dart';
import '../theme.dart';
import '../widgets/kit.dart';

/// Vrai seulement dans un navigateur, tant que Bubu n'est pas sur l'écran d'accueil.
bool aInstaller = kIsWeb && !dejaInstalle();
String get texteInstaller => 'Installer sur mon ${switch (defaultTargetPlatform) { TargetPlatform.iOS => 'iPhone', TargetPlatform.android => 'Android', _ => 'téléphone' }}';

class Installer extends StatelessWidget {
  const Installer({super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c, p = defaultTargetPlatform;
    Widget etape(int n, IconData i, String t, [String? aide]) => Padding(padding: const EdgeInsets.only(bottom: 12), child: Carte(child: Row(children: [
      Container(width: 44, height: 44, alignment: Alignment.center, decoration: BoxDecoration(color: c.choix, shape: BoxShape.circle), child: Text('$n', style: titre(20, encre))), const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: TextStyle(color: c.texte, fontWeight: FontWeight.w800, fontSize: 16.5)), if (aide != null) Text(aide, style: TextStyle(color: c.doux, fontSize: 14.5))])),
      const SizedBox(width: 10), ExcludeSemantics(child: Icon(i, color: c.accent, size: 28)),
    ])));
    final iphone = [
      const Intertitre('Sur iPhone'),
      etape(1, Icons.explore_outlined, 'Ouvre cette page dans Safari', 'Depuis Instagram ou TikTok, l\'installation ne marche pas.'),
      etape(2, Icons.ios_share_rounded, 'Touche le bouton Partager', 'Tu ne le vois pas ? Touche d\'abord les trois points.'),
      etape(3, Icons.add_box_outlined, 'Choisis « Sur l\'écran d\'accueil »', 'Fais défiler la liste pour le trouver, puis touche « Ajouter ».'),
      etape(4, Icons.touch_app_outlined, 'Ouvre Bubu avec sa nouvelle icône', 'Règle tes réveils ici : ceux de Safari ne suivent pas.'),
      Carte(couleur: c.carte2, child: Text('La nuit, laisse Bubu ouvert, le téléphone branché et le son monté. Avant de dormir, choisis ta sonnerie dans ton réveil : si tu l\'entends, tout va bien. L\'écran reste allumé tout seul. Sur iPhone, Bubu ne peut pas sonner s\'il est fermé.', style: TextStyle(color: c.texte, fontWeight: FontWeight.w700, fontSize: 15))),
      const SizedBox(height: 14),
    ];
    final android = [
      const Intertitre('Sur Android'),
      etape(1, Icons.download_rounded, 'Télécharge Debout Bubu', 'Le fichier pèse environ 40 Mo.'),
      etape(2, Icons.verified_user_outlined, 'Ouvre le fichier et accepte', 'Ton téléphone prévient que l\'app ne vient pas du Play Store.'),
      etape(3, Icons.alarm_on_rounded, 'Autorise les alarmes et les notifications', 'Pas besoin de laisser l\'app ouverte la nuit.'),
      Bouton('Télécharger pour Android', () => ouvrirLien(lienAndroid), icone: Icons.download_rounded),
      const SizedBox(height: 14),
    ];
    return PageSimple(nom: 'Installer Bubu', enfants: [if (p != TargetPlatform.android) ...iphone, if (p != TargetPlatform.iOS) ...android]);
  }
}
