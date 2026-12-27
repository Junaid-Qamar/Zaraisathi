import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import { initializeTestEnvironment, assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { doc, setDoc, getDoc, updateDoc, serverTimestamp, writeBatch } from 'firebase/firestore';

let env;
const profile = (name, role='farmer', facilitatorId='') => ({
  name, email: name.toLowerCase()+'@example.test', phone:'', district:'Sahiwal',
  role, requestedRole:'farmer', facilitatorId, requestStatus:'none'
});
const farm = () => ({name:'Plot 1',area:5,district:'Sahiwal',village:'Chak 1',notes:'',
  createdAt:serverTimestamp(),updatedAt:serverTimestamp()});
const db = (u)=>env.authenticatedContext(u,{email:u+'@example.test'}).firestore();
before(async()=>{
  env=await initializeTestEnvironment({projectId:'demo-zaraisaathi',
    firestore:{rules:readFileSync(new URL('../firestore.rules',import.meta.url),'utf8')}});
});
beforeEach(async()=>{
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async(ctx)=>{
    const fs=ctx.firestore();
    await Promise.all([
      setDoc(doc(fs,'users/ali'),profile('Ali','farmer','fac')),
      setDoc(doc(fs,'users/bilal'),profile('Bilal')),
      setDoc(doc(fs,'users/fac'),profile('Fac','facilitator')),
      setDoc(doc(fs,'users/adv'),profile('Adv','advisor')),
      setDoc(doc(fs,'users/admin'),profile('Admin','admin')),
      setDoc(doc(fs,'staff/adv'),{name:'Adv',district:'Sahiwal',role:'advisor'}),
      setDoc(doc(fs,'users/ali/farms/one'),farm())
    ]);
  });
});
after(async()=>await env?.cleanup());
test('anonymous user cannot read farmer data',async()=>{
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(),'users/ali/farms/one')));
});
test('owner and assigned facilitator can read; strangers and advisor cannot',async()=>{
  await assertSucceeds(getDoc(doc(db('ali'),'users/ali/farms/one')));
  await assertSucceeds(getDoc(doc(db('fac'),'users/ali/farms/one')));
  await assertFails(getDoc(doc(db('bilal'),'users/ali/farms/one')));
  await assertFails(getDoc(doc(db('adv'),'users/ali/farms/one')));
});
test('owner can add valid farm, but not invalid or someone else’s',async()=>{
  await assertSucceeds(setDoc(doc(db('ali'),'users/ali/farms/two'),farm()));
  await assertFails(setDoc(doc(db('ali'),'users/ali/farms/bad'),{...farm(),area:-1}));
  await assertFails(setDoc(doc(db('bilal'),'users/ali/farms/three'),farm()));
});
test('user cannot self-promote or forge a staff directory entry',async()=>{
  await assertFails(updateDoc(doc(db('ali'),'users/ali'),{role:'admin'}));
  await assertFails(setDoc(doc(db('ali'),'staff/ali'),{name:'Ali',district:'Sahiwal',role:'advisor'}));
  await assertFails(setDoc(doc(db('eve'),'users/eve'),profile('Eve','admin')));
  await assertSucceeds(setDoc(doc(db('eve'),'users/eve'),profile('Eve')));
});
test('admin can approve staff; regular farmer cannot',async()=>{
  await assertFails(updateDoc(doc(db('ali'),'users/bilal'),{role:'advisor',requestStatus:'approved'}));
  const fs=db('admin'), batch=writeBatch(fs);
  batch.update(doc(fs,'users/bilal'),{role:'advisor',requestStatus:'approved'});
  batch.set(doc(fs,'staff/bilal'),{name:'Bilal',district:'Sahiwal',role:'advisor'});
  await assertSucceeds(batch.commit());
});
test('consultation participants can reply; unrelated users and sender spoofing denied',async()=>{
  const fs=db('ali'),batch=writeBatch(fs);
  batch.set(doc(fs,'consultations/thread'),{farmerId:'ali',farmerName:'Ali',advisorId:'adv',advisorName:'Adv',subject:'Wheat',status:'Open',
    createdAt:serverTimestamp(),updatedAt:serverTimestamp()});
  batch.set(doc(fs,'consultations/thread/messages/first'),{senderId:'ali',text:'Hello',createdAt:serverTimestamp()});
  await assertSucceeds(batch.commit());
  await assertSucceeds(getDoc(doc(db('adv'),'consultations/thread/messages/first')));
  await assertFails(getDoc(doc(db('bilal'),'consultations/thread/messages/first')));
  await assertFails(setDoc(doc(db('adv'),'consultations/thread/messages/fake'),{senderId:'ali',text:'Spoof',createdAt:serverTimestamp()}));
  await assertSucceeds(setDoc(doc(db('adv'),'consultations/thread/messages/reply'),{senderId:'adv',text:'Reply',createdAt:serverTimestamp()}));
});
