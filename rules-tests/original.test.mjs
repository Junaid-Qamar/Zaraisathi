import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import { initializeTestEnvironment, assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { collection, doc, setDoc, getDoc, getDocs, getCountFromServer, updateDoc, deleteDoc, query, where, writeBatch, serverTimestamp, Timestamp } from 'firebase/firestore';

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
      setDoc(doc(fs, 'advisors/adv'), { name: 'Adv', district: 'Sahiwal' }),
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


const stamps = (actor, create = false) => ({
  updatedAt: serverTimestamp(), updatedBy: actor,
  ...(create ? { createdAt: serverTimestamp(), createdBy: actor } : {}),
});
const question = (farmer, farmerName, advisor) => ({
  farmerId: farmer, farmerName, advisorId: advisor,
  category: 'irrigation', question: 'When should I water my wheat?', status: 'pending',
  ...stamps(farmer, true),
});

test('approval atomically publishes directory; farmer sends, advisor replies, farmer closes', async () => {
  const admin = db('admin');
  const farmer = db('bilal');
  const advisor = db('pending');
  await assertFails(updateDoc(doc(farmer, 'users/bilal'), {advisorId: 'pending', ...stamps('bilal')}));
  await assertFails(setDoc(doc(admin, 'advisors/pending'), {name: 'Pending', district: 'Sahiwal'}));
  const approval = writeBatch(admin);
  approval.update(doc(admin, 'users/pending'), {status: 'active', ...stamps('admin')});
  approval.set(doc(admin, 'advisors/pending'), {name: 'Pending', district: 'Sahiwal'});
  approval.set(doc(admin, 'activity_logs/approval'), {title: 'Account active', detail: 'Pending', tag: '', ...stamps('admin', true)});
  await assertSucceeds(approval.commit());
  const profileAfter = await assertSucceeds(getDoc(doc(advisor, 'users/pending')));
  if (profileAfter.data().status !== 'active') throw new Error('Approval status did not commit');
  const directory = await assertSucceeds(getDocs(collection(farmer, 'advisors')));
  if (!directory.docs.some(d => d.id === 'pending')) throw new Error('Advisor missing from directory');

  await assertFails(setDoc(doc(farmer, 'advisor_requests/unselected'), question('bilal', 'Bilal', 'pending')));
  await assertSucceeds(updateDoc(doc(farmer, 'users/bilal'), {advisorId: 'pending', ...stamps('bilal')}));
  await assertSucceeds(setDoc(doc(farmer, 'advisor_requests/consult'), question('bilal', 'Bilal', 'pending')));
  const inbox = await assertSucceeds(getDocs(query(collection(advisor, 'advisor_requests'), where('advisorId', '==', 'pending'))));
  if (!inbox.docs.some(d => d.id === 'consult')) throw new Error('Question not visible to advisor');
  const assigned = await assertSucceeds(getDocs(query(collection(advisor, 'users'), where('advisorId', '==', 'pending'))));
  if (!assigned.docs.some(d => d.id === 'bilal')) throw new Error('Farmer not visible to assigned advisor');
  await assertFails(getDoc(doc(db('adv'), 'advisor_requests/consult')));
  await assertFails(getDoc(doc(db('ali'), 'advisor_requests/consult')));
  await assertSucceeds(updateDoc(doc(advisor, 'advisor_requests/consult'), {status: 'underReview', ...stamps('pending')}));
  const reply = writeBatch(advisor);
  reply.set(doc(advisor, 'advisor_responses/answer'), {
    requestId: 'consult', farmerId: 'bilal', advisorId: 'pending', message: 'Check soil moisture first.',
    ...stamps('pending', true),
  });
  reply.update(doc(advisor, 'advisor_requests/consult'), {status: 'answered', ...stamps('pending')});
  await assertSucceeds(reply.commit());
  const responses = await assertSucceeds(getDocs(query(collection(farmer, 'advisor_responses'),
    where('requestId', '==', 'consult'), where('farmerId', '==', 'bilal'))));
  if (responses.docs.length !== 1) throw new Error('Reply missing from farmer');
  await assertSucceeds(updateDoc(doc(farmer, 'advisor_requests/consult'), {status: 'closed', ...stamps('bilal')}));
  await assertFails(updateDoc(doc(advisor, 'advisor_requests/consult'), {status: 'answered', ...stamps('pending')}));
  await assertFails(setDoc(doc(advisor, 'advisor_responses/late'), {requestId: 'consult', farmerId: 'bilal', advisorId: 'pending',
    message: 'Late reply', ...stamps('pending', true)}));

  // A suspended advisor cannot receive new questions even from an existing farmer.
  const suspension = writeBatch(admin);
  suspension.update(doc(admin, 'users/pending'), {status: 'suspended', ...stamps('admin')});
  suspension.delete(doc(admin, 'advisors/pending'));
  await assertSucceeds(suspension.commit());
  await assertFails(setDoc(doc(farmer, 'advisor_requests/after-suspension'), question('bilal', 'Bilal', 'pending')));
  await assertFails(getDoc(doc(advisor, 'advisor_requests/consult')));
});

test('administrator content management and advisor authorship work with actual collections', async () => {
  const admin = db('admin'), advisor = db('adv'), farmer = db('ali');
  for (const name of ['announcements', 'villages', 'guidance_categories']) {
    const payload = {title: 'New record', detail: 'Details', tag: 'Administrator', ...stamps('admin', true)};
    await assertSucceeds(setDoc(doc(admin, name, 'created'), payload));
    await assertSucceeds(getDoc(doc(farmer, name, 'created')));
    await assertFails(setDoc(doc(farmer, name, 'forbidden'), {...payload, ...stamps('ali', true)}));
    await assertFails(deleteDoc(doc(advisor, name, 'created')));
    await assertSucceeds(deleteDoc(doc(admin, name, 'created')));
  }
  const own = {title: 'Water guidance', detail: 'Check moisture', tag: 'Adv', ...stamps('adv', true)};
  await assertSucceeds(setDoc(doc(advisor, 'announcements/own'), own));
  await assertSucceeds(getDoc(doc(farmer, 'announcements/own')));
  await assertFails(setDoc(doc(advisor, 'villages/forbidden'), own));
  await assertFails(setDoc(doc(db('pending'), 'announcements/pending'), {...own, ...stamps('pending', true)}));
  await assertSucceeds(deleteDoc(doc(advisor, 'announcements/own')));
});

test('advisor can see consenting farmer records and adjust only planned irrigation', async () => {
  const farmer = db('ali'), advisor = db('adv');
  await assertSucceeds(setDoc(doc(farmer, 'irrigation_schedules/plan'), {
    userId: 'ali', farmId: 'one', cropId: 'one', date: Timestamp.fromDate(new Date('2027-01-01')),
    estimatedLitres: 100, status: 'scheduled', ...stamps('ali', true),
  }));
  await assertSucceeds(getDocs(query(collection(advisor, 'farms'), where('userId', '==', 'ali'))));
  await assertSucceeds(getDocs(query(collection(advisor, 'crops'), where('userId', '==', 'ali'))));
  await assertSucceeds(getDocs(query(collection(advisor, 'irrigation_schedules'), where('userId', '==', 'ali'))));
  await assertSucceeds(updateDoc(doc(advisor, 'irrigation_schedules/plan'), {
    date: Timestamp.fromDate(new Date('2027-01-02')), advisorNote: 'Check the field first.', ...stamps('adv'),
  }));
  await assertFails(updateDoc(doc(advisor, 'irrigation_schedules/plan'), {estimatedLitres: 500, ...stamps('adv')}));
  await assertFails(getDocs(query(collection(advisor, 'farms'), where('userId', '==', 'bilal'))));
  await assertFails(updateDoc(doc(db('pending'), 'irrigation_schedules/plan'), {
    date: Timestamp.fromDate(new Date('2027-01-03')), advisorNote: 'No access', ...stamps('pending'),
  }));
});
