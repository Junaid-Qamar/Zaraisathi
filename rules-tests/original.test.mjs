import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import { initializeTestEnvironment, assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { ref as storageRef, uploadBytes, getMetadata, deleteObject } from 'firebase/storage';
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
    storage: { rules: readFileSync(new URL('../firebase/storage.rules', import.meta.url), 'utf8') },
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
  const stranger = db('ali');
  const unauthorized = writeBatch(stranger);
  unauthorized.set(doc(stranger, 'advisor_responses/spoof'), {
    requestId:'consult', farmerId:'bilal', advisorId:'pending', message:'Spoofed', ...stamps('ali',true),
  });
  unauthorized.update(doc(stranger, 'advisor_requests/consult'), {status:'pending', ...stamps('ali')});
  await assertFails(unauthorized.commit());
  await assertFails(setDoc(doc(farmer,'advisor_responses/no-transaction'), {
    requestId:'consult', farmerId:'bilal', advisorId:'pending', message:'Standalone', ...stamps('bilal',true),
  }));
  const followup = writeBatch(farmer);
  followup.set(doc(farmer,'advisor_responses/followup'), {
    requestId:'consult', farmerId:'bilal', advisorId:'pending', message:'When should I check?', ...stamps('bilal',true),
  });
  followup.update(doc(farmer,'advisor_requests/consult'), {status:'pending', ...stamps('bilal')});
  await assertSucceeds(followup.commit());
  const reopened = await assertSucceeds(getDoc(doc(advisor,'advisor_requests/consult')));
  if(reopened.data().status !== 'pending') throw new Error('Follow-up did not return to pending');
  const messages = await assertSucceeds(getDocs(query(collection(advisor,'advisor_responses'), where('requestId','==','consult'),where('advisorId','==','pending'))));
  if(messages.docs.length !== 2) throw new Error('Follow-up missing for advisor');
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

test('water alert preferences and private inbox protect consent and server-owned delivery', async () => {
  const farmer = db('ali'), facilitator = db('fac'), advisor = db('adv'), other = db('bilal');
  const prefs = {enabled:true,email:true,language:'ur',updatedAt:serverTimestamp()};
  await assertSucceeds(setDoc(doc(farmer,'water_preferences/ali'),prefs));
  await assertFails(setDoc(doc(facilitator,'water_preferences/ali'),prefs));
  await assertFails(setDoc(doc(advisor,'water_preferences/adv'),prefs));
  await assertSucceeds(setDoc(doc(advisor,'water_preferences/adv'),{...prefs,enabled:false}));
  await assertFails(updateDoc(doc(farmer,'water_preferences/ali'),{emailAddress:'someone@example.test'}));
  await assertFails(getDoc(doc(other,'water_preferences/ali')));
  await assertFails(setDoc(doc(farmer,'users/ali/water_alerts/fake'),{type:'rain',read:false}));
  await assertFails(setDoc(doc(farmer,'mail/fake'),{to:['any@example.test']}));
  await env.withSecurityRulesDisabled(async ctx=>{
    await setDoc(doc(ctx.firestore(),'users/ali/water_alerts/real'),{type:'rain',read:false,createdAt:serverTimestamp()});
  });
  await assertSucceeds(getDocs(collection(farmer,'users/ali/water_alerts')));
  await assertFails(getDocs(collection(advisor,'users/ali/water_alerts')));
  await assertFails(getDocs(collection(facilitator,'users/ali/water_alerts')));
  await assertSucceeds(updateDoc(doc(farmer,'users/ali/water_alerts/real'),{read:true}));
  await assertFails(updateDoc(doc(farmer,'users/ali/water_alerts/real'),{type:'due'}));
  await assertFails(getDocs(collection(db('ali',false),'users/ali/water_alerts')));
});

test('village water turns and issues are restricted to the assigned farmer and facilitator', async () => {
  const farmer=db('ali'), fac=db('fac'), advisor=db('adv'), other=db('bilal');
  const turn={start:Timestamp.fromDate(new Date('2027-01-01T10:00:00Z')),minutes:60,
    source:'canal',completed:false,createdAt:serverTimestamp()};
  await assertSucceeds(setDoc(doc(fac,'users/ali/water_turns/turn'),turn));
  await assertFails(setDoc(doc(farmer,'users/ali/water_turns/forged'),turn));
  await assertFails(setDoc(doc(fac,'users/bilal/water_turns/forged'),turn));
  await assertFails(setDoc(doc(fac,'users/ali/water_turns/invalid'),{...turn,minutes:9999}));
  await assertSucceeds(getDocs(collection(farmer,'users/ali/water_turns')));
  await assertSucceeds(getDocs(collection(advisor,'users/ali/water_turns')));
  await assertFails(getDocs(collection(other,'users/ali/water_turns')));
  await assertFails(updateDoc(doc(farmer,'users/ali/water_turns/turn'),{minutes:120}));
  await assertSucceeds(updateDoc(doc(farmer,'users/ali/water_turns/turn'),{completed:true}));
  const issue={category:'leak',details:'Channel needs repair',resolved:false,createdAt:serverTimestamp()};
  await assertSucceeds(setDoc(doc(farmer,'users/ali/water_issues/issue'),issue));
  await assertSucceeds(getDocs(collection(fac,'users/ali/water_issues')));
  await assertFails(getDocs(collection(other,'users/ali/water_issues')));
  await assertFails(updateDoc(doc(farmer,'users/ali/water_issues/issue'),{resolved:true}));
  await assertSucceeds(updateDoc(doc(fac,'users/ali/water_issues/issue'),{resolved:true}));
});

test('community posts, comments and reactions enforce verified membership and authorship', async () => {
  const ali = db('ali'), bilal = db('bilal');
  const post = (uid, name, photoPath = '') => ({ authorId: uid, authorName: name,
    text: 'How can I save irrigation water?', photoPath, createdAt: serverTimestamp() });
  await assertSucceeds(setDoc(doc(ali, 'community_posts/one'), post('ali', 'Ali')));
  await assertSucceeds(getDocs(collection(bilal, 'community_posts')));
  await assertSucceeds(getDoc(doc(db('adv'), 'community_posts/one')));
  await assertFails(getDoc(doc(db('pending'), 'community_posts/one')));
  await assertFails(getDoc(doc(db('ali', false), 'community_posts/one')));
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'community_posts/one')));
  await assertFails(setDoc(doc(bilal, 'community_posts/spoof'), post('ali', 'Ali')));
  await assertFails(setDoc(doc(bilal, 'community_posts/spoofname'), post('bilal', 'Ali')));
  await assertFails(setDoc(doc(ali, 'community_posts/abcdefghijklmnopqrst'), post('ali', 'Ali', 'communityPhotos/bilal/abcdefghijklmnopqrst')));
  await assertSucceeds(setDoc(doc(ali, 'community_posts/abcdefghijklmnopqrst'), post('ali', 'Ali', 'communityPhotos/ali/abcdefghijklmnopqrst')));
  await assertFails(updateDoc(doc(ali, 'community_posts/one'), { authorName: 'Fake' }));
  const comment = { authorId: 'bilal', authorName: 'Bilal', text: 'Check soil moisture.', createdAt: serverTimestamp() };
  await assertSucceeds(setDoc(doc(bilal, 'community_posts/one/comments/reply'), comment));
  await assertFails(setDoc(doc(ali, 'community_posts/one/comments/spoof'), comment));
  await assertSucceeds(setDoc(doc(bilal, 'community_posts/one/reactions/bilal'), { createdAt: serverTimestamp() }));
  await assertFails(setDoc(doc(bilal, 'community_posts/one/reactions/ali'), { createdAt: serverTimestamp() }));
  await assertFails(setDoc(doc(bilal, 'community_posts/one/reactions/bilal'), { createdAt: serverTimestamp() }));
  await assertSucceeds(deleteDoc(doc(bilal, 'community_posts/one/reactions/bilal')));
  await assertFails(deleteDoc(doc(bilal, 'community_posts/one')));
  await assertSucceeds(deleteDoc(doc(ali, 'community_posts/one')));
  await assertFails(getDocs(collection(bilal, 'community_posts/one/comments')));
  await assertFails(setDoc(doc(bilal, 'community_posts/one/comments/orphan'), comment));
});

test('community and advisor photo storage enforces membership, ownership and request participants', async () => {
  const storage = (uid, verified = true) => env.authenticatedContext(uid,
    { email: uid + '@example.test', email_verified: verified }).storage();
  const id = 'AbCdEfGhIjKlMnOpQrSt';
  const community = 'communityPhotos/ali/' + id;
  const image = new Uint8Array([0xff, 0xd8, 0xff, 0xd9]);
  const jpeg = { contentType: 'image/jpeg' };
  const object = (uid, path, verified = true) => storageRef(storage(uid, verified), path);
  await assertFails(uploadBytes(object('bilal', community), image, jpeg));
  await assertFails(uploadBytes(object('ali', community, false), image, jpeg));
  await assertFails(uploadBytes(object('ali', community), image, { contentType: 'text/plain' }));
  await assertSucceeds(uploadBytes(object('ali', community), image, jpeg));
  await assertFails(getMetadata(object('bilal', community)));
  await assertSucceeds(setDoc(doc(db('ali'), 'community_posts/' + id), {
    authorId: 'ali', authorName: 'Ali', text: 'A field photo', photoPath: community, createdAt: serverTimestamp(),
  }));
  await assertSucceeds(getMetadata(object('bilal', community)));
  await assertFails(getMetadata(object('pending', community)));
  await assertFails(getMetadata(object('ali', community, false)));
  await assertFails(deleteObject(object('bilal', community)));
  await assertSucceeds(deleteDoc(doc(db('ali'), 'community_posts/' + id)));
  await assertFails(getMetadata(object('bilal', community)));
  await assertSucceeds(deleteObject(object('ali', community)));

  const requestId = 'XyZaBcDeFgHiJkLmNoPq';
  const privatePath = 'advisorPhotos/ali/' + requestId;
  await assertSucceeds(uploadBytes(object('ali', privatePath), image, jpeg));
  await assertFails(getMetadata(object('adv', privatePath)));
  await assertSucceeds(setDoc(doc(db('ali'), 'advisor_requests/' + requestId), {
    ...question('ali', 'Ali', 'adv'), photoPath: privatePath,
  }));
  await assertSucceeds(getMetadata(object('ali', privatePath)));
  await assertSucceeds(getMetadata(object('adv', privatePath)));
  await assertFails(getMetadata(object('fac', privatePath)));
  await assertFails(getMetadata(object('bilal', privatePath)));
  await assertFails(getMetadata(object('pending', privatePath)));
  await assertFails(getMetadata(object('adv', privatePath, false)));
  await assertFails(deleteObject(object('adv', privatePath)));
  await assertFails(setDoc(doc(db('ali'), 'advisor_requests/AnotherValidId123456'), {
    ...question('ali', 'Ali', 'adv'), photoPath: privatePath,
  }));
  await assertSucceeds(deleteDoc(doc(db('ali'), 'advisor_requests/' + requestId)));
  await assertFails(getMetadata(object('adv', privatePath)));
  await assertSucceeds(deleteObject(object('ali', privatePath)));
});
