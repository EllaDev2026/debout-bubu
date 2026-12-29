import test from 'node:test';
import assert from 'node:assert/strict';
import { creerSauvegarde, TAILLE_MAX } from './sauvegarde.js';

const memoire = () => { const m = new Map(); return { m, ecrire: async (n, t) => { m.set(n, t); }, lire: async (n) => m.get(n) ?? null, effacer: async (n) => { m.delete(n); } }; };
const A = 'BUBU-ABCD-EFGH-JKMN-2345', B = 'BUBU-ABCD-EFGH-JKMN-2346', bon = { r: [], e: [], v: {}, g: { n: 'Awa' }, p: { c: 12 } };
const q = (methode, code, corps) => new Request('http://x/api/sauvegarde', { method: methode, headers: code ? { authorization: `Bearer ${code}` } : {}, body: corps === undefined ? undefined : typeof corps === 'string' ? corps : JSON.stringify(corps) });

test('ranger, relire, remplacer, effacer', async () => {
  const s = memoire(), f = creerSauvegarde(s);
  assert.equal((await f(q('GET', A))).status, 404);
  assert.equal((await f(q('PUT', A, bon))).status, 200);
  assert.deepEqual((await (await f(q('GET', A))).json()).donnees, bon);
  await f(q('PUT', A, { ...bon, p: { c: 20 } })); assert.equal((await (await f(q('GET', A))).json()).donnees.p.c, 20); assert.equal(s.m.size, 1);
  assert.equal((await f(q('DELETE', A))).status, 204); assert.equal((await f(q('GET', A))).status, 404);
});
test('un code ne voit jamais les données d\'un autre, et n\'est pas gardé en clair', async () => {
  const s = memoire(), f = creerSauvegarde(s); await f(q('PUT', A, bon));
  assert.equal((await f(q('GET', B))).status, 404); assert.ok(![...s.m.keys(), ...s.m.values()].some((x) => x.includes('ABCD')));
});
test('refuse les mauvais codes et les mauvaises données', async () => {
  const s = memoire(), f = creerSauvegarde(s);
  for (const c of [null, 'x', 'BUBU-abcd-efgh-jkmn-2345', '../../secret', A + 'X']) assert.equal((await f(q('GET', c))).status, 401);
  for (const d of ['pas du json', '[]', 'null', { r: 1 }]) assert.equal((await f(q('PUT', A, d))).status, 400);
  assert.equal((await f(q('PUT', A, { ...bon, x: 'a'.repeat(TAILLE_MAX) }))).status, 413); assert.equal((await f(q('POST', A, bon))).status, 405); assert.equal(s.m.size, 0);
});
test('une panne du stockage donne une réponse propre, sans détail', async () => {
  const f = creerSauvegarde({ lire: async () => { throw new Error('mot de passe 123'); } }), r = await f(q('GET', A));
  assert.equal(r.status, 500); assert.ok(!(await r.text()).includes('123'));
});
