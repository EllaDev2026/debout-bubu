// L'adresse /api/sauvegarde sur Vercel. Les fichiers vont dans un espace Vercel Blob privé.
import { del, get, put } from '@vercel/blob';
import { creerSauvegarde } from '../serveur/sauvegarde.js';

const repondre = creerSauvegarde({
  ecrire: (nom, texte) => put(nom, texte, { access: 'private', allowOverwrite: true, addRandomSuffix: false, contentType: 'application/json' }),
  lire: async (nom) => { const f = await get(nom, { access: 'private', useCache: false }); return f?.statusCode === 200 ? new Response(f.stream).text() : null; },
  effacer: (nom) => del(nom),
});
export const GET = repondre, PUT = repondre, DELETE = repondre;
