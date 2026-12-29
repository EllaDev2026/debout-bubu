// Montre l'app sur l'ordinateur : node outils/serveur.js puis http://localhost:8099
// La sauvegarde marche aussi ici : elle écrit dans le dossier .sauvegardes au lieu de Vercel.
import fs from 'node:fs'; import http from 'node:http'; import path from 'node:path'; import { fileURLToPath } from 'node:url';
import { creerSauvegarde, TAILLE_MAX } from '../serveur/sauvegarde.js';
const projet = path.join(path.dirname(fileURLToPath(import.meta.url)), '..'), racine = path.join(projet, 'build', 'web'), coffre = path.join(projet, '.sauvegardes');
const types = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.mjs': 'text/javascript', '.json': 'application/json', '.wasm': 'application/wasm', '.webp': 'image/webp', '.png': 'image/png', '.wav': 'audio/wav', '.ttf': 'font/ttf', '.otf': 'font/otf' };
const ou = (nom) => path.join(coffre, path.basename(nom));
const api = creerSauvegarde({
  ecrire: async (n, t) => { fs.mkdirSync(coffre, { recursive: true }); fs.writeFileSync(ou(n), t); },
  lire: async (n) => (fs.existsSync(ou(n)) ? fs.readFileSync(ou(n), 'utf8') : null),
  effacer: async (n) => fs.rmSync(ou(n), { force: true }),
});
http.createServer(async (q, r) => {
  const url = new URL(q.url, 'http://x');
  if (url.pathname === '/api/sauvegarde') {
    const morceaux = []; let n = 0;
    for await (const m of q) { n += m.length; if (n > TAILLE_MAX + 1) { r.writeHead(413); return r.end(); } morceaux.push(m); }
    const s = await api(new Request(url, { method: q.method, headers: { authorization: q.headers.authorization ?? '' }, body: n ? Buffer.concat(morceaux) : undefined }));
    r.writeHead(s.status, Object.fromEntries(s.headers)); return r.end(await s.text());
  }
  let f; try { f = path.normalize(path.join(racine, decodeURIComponent(url.pathname))); } catch { r.writeHead(400); return r.end(); }
  if (f !== racine && !f.startsWith(racine + path.sep)) { r.writeHead(403); return r.end(); }
  const g = fs.existsSync(f) && fs.statSync(f).isFile() ? f : path.join(racine, 'index.html');
  fs.readFile(g, (e, d) => { if (e) { r.writeHead(404); return r.end('Lance d\'abord : flutter build web'); } r.writeHead(200, { 'Content-Type': types[path.extname(g)] || 'application/octet-stream', 'Cache-Control': 'no-cache' }); r.end(d); });
}).listen(8099, '127.0.0.1');
