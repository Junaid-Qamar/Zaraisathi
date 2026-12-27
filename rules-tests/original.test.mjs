import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import { initializeTestEnvironment, assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { collection, doc, setDoc, getDoc, getCountFromServer, updateDoc, serverTimestamp } from 'firebase/firestore';

let env;
const profile = (name, role = 'farmer', extra = {}) => ({
  name, phone: '', village: 'Chak 1', district: 'Sahiwal',
  email: name.toLowerCase() + '@example.test', role, status: 'active', ...extra,
});
const db = (uid, verified = true) =>
  env.authenticatedContext(uid, { email: uid + '@example.test', email_verified: verified }).firestore();
const farm = (owner, actor = owner, area = 5) => ({
  userId: owner, name: 'Field 1', area,
  createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
  createdBy: actor, updatedBy: actor,
});
before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-zaraisaathi',
    firestore: { rules: readFileSync(new URL('../firebase/firestore.rules', import.meta.url), 'utf8') },
  });
});
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const fs = ctx.firestore();
    await Promise.all([
      setDoc(doc(fs, 'users/ali'), profile('Ali', 'farmer', { facilitatorId: 'fac', advisorId: 'adv' })),
      setDoc(doc(fs, 'users/bilal'), profile('Bilal')),
      setDoc(doc(fs, 'users/fac'), profile('Fac', 'facilitator')),
      setDoc(doc(fs, 'users/adv'), profile('Adv', 'advisor')),
      setDoc(doc(fs, 'users/admin'), profile('Admin', 'admin')),
      setDoc(doc(fs, 'users/pending'), profile('Pending', 'advisor', { status: 'pending' })),
      setDoc(doc(fs, 'farms/one'), farm('ali')),
      setDoc(doc(fs, 'crops/one'), { userId: 'ali', farmId: 'one' }),
      setDoc(doc(fs, 'advisor_requests/one'), { farmerId: 'ali', advisorId: 'adv' }),
    ]);
  });
});
after(async () => await env?.cleanup());
test('original app farm data is restricted to owner, assigned staff and administrator', async () => {
  await assertSucceeds(getDoc(doc(db('ali'), 'farms/one')));
  await assertSucceeds(getDoc(doc(db('fac'), 'farms/one')));
  await assertSucceeds(getDoc(doc(db('adv'), 'farms/one')));
  await assertSucceeds(getDoc(doc(db('admin'), 'farms/one')));
  await assertFails(getDoc(doc(db('bilal'), 'farms/one')));
  await assertFails(getDoc(doc(db('pending'), 'farms/one')));
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'farms/one')));
});
test('farm writes require permission, verified email and valid area', async () => {
  await assertSucceeds(setDoc(doc(db('ali'), 'farms/two'), farm('ali')));
  await assertSucceeds(setDoc(doc(db('fac'), 'farms/three'), farm('ali', 'fac')));
  await assertFails(setDoc(doc(db('bilal'), 'farms/four'), farm('ali', 'bilal')));
  await assertFails(setDoc(doc(db('adv'), 'farms/five'), farm('ali', 'adv')));
  await assertFails(setDoc(doc(db('ali', false), 'farms/six'), farm('ali')));
  await assertFails(setDoc(doc(db('ali'), 'farms/seven'), farm('ali', 'ali', -1)));
});
test('self-promotion denied; admin may grant approved role', async () => {
  await assertFails(updateDoc(doc(db('ali'), 'users/ali'), { role: 'admin' }));
  await assertFails(updateDoc(doc(db('pending'), 'users/pending'), { status: 'active' }));
  await assertSucceeds(updateDoc(doc(db('admin'), 'users/pending'), { status: 'active' }));
});

test('administrator can count platform records, other roles cannot count across users', async () => {
  for (const name of ['farms', 'crops', 'advisor_requests']) {
    const result = await assertSucceeds(getCountFromServer(collection(db('admin'), name)));
    if (result.data().count !== 1) throw new Error(`Incorrect ${name} count`);
    await assertFails(getCountFromServer(collection(db('bilal'), name)));
    await assertFails(getCountFromServer(collection(db('admin', false), name)));
    await assertFails(getCountFromServer(collection(db('pending'), name)));
  }
});
