// La sauvegarde en ligne : ranger, relire et effacer les données d'une personne grâce à son code secret.
// Pas de compte : le code est tiré au hasard sur le téléphone (80 bits), et le serveur n'en garde que l'empreinte.
import { createHash } from 'node:crypto';

export const TAILLE_MAX = 200_000;
const FORME = /^BUBU(-[A-HJ-NP-Z2-9]{4}){4}$/;
const rep = (statut, corps) => new Response(corps === undefined ? null : JSON.stringify(corps), { status: statut, headers: { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' } });
const objet = (x) => x !== null && typeof x === 'object' && !Array.isArray(x);
const valable = (d) => objet(d) && Array.isArray(d.r) && Array.isArray(d.e) && objet(d.v) && objet(d.g) && objet(d.p);

/** magasin : { ecrire(nom, texte), lire(nom) -> texte ou null, effacer(nom) } */
export function creerSauvegarde(magasin) {
  return async function repondre(requete) {
    try {
      // Le code voyage dans un en-tête, jamais dans l'adresse : une adresse reste dans les historiques.
      const code = (requete.headers.get('authorization') ?? '').replace(/^Bearer /, '');
      if (!FORME.test(code)) return rep(401, { erreur: 'Code invalide' });
      const nom = `sauvegardes/${createHash('sha256').update(code).digest('hex')}.json`;
      if (requete.method === 'GET') {
        const texte = await magasin.lire(nom);
        return texte === null ? rep(404, { erreur: 'Aucune sauvegarde pour ce code' }) : rep(200, JSON.parse(texte));
      }
      if (requete.method === 'PUT') {
        if (Number(requete.headers.get('content-length') ?? 0) > TAILLE_MAX) return rep(413, { erreur: 'Trop de données' });
        const texte = await requete.text();
        if (Buffer.byteLength(texte) > TAILLE_MAX) return rep(413, { erreur: 'Trop de données' });
        let donnees;
        try { donnees = JSON.parse(texte); } catch { return rep(400, { erreur: 'Données illisibles' }); }
        if (!valable(donnees)) return rep(400, { erreur: 'Données incomplètes' });
        const quand = new Date().toISOString();
        await magasin.ecrire(nom, JSON.stringify({ quand, donnees }));
        return rep(200, { quand });
      }
      if (requete.method === 'DELETE') { await magasin.effacer(nom); return rep(204); }
      return rep(405, { erreur: 'Méthode inconnue' });
    } catch (e) {
      console.error('Sauvegarde :', e?.name, e?.message);
      return rep(500, { erreur: 'Le serveur a un souci, réessaie plus tard' });
    }
  };
}
