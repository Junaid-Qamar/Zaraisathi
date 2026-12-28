const {initializeApp} = require('firebase-admin/app');
const {getFirestore, FieldValue, FieldPath, Timestamp} = require('firebase-admin/firestore');
const {getAuth} = require('firebase-admin/auth');
const {onSchedule} = require('firebase-functions/v2/scheduler');
const {onDocumentCreated} = require('firebase-functions/v2/firestore');
const {defineBoolean} = require('firebase-functions/params');
const {logger} = require('firebase-functions');
const {createHash} = require('node:crypto');
const engine = require('./water_engine');
initializeApp();
const db = getFirestore();
const emailQueue = defineBoolean('WATER_EMAIL_QUEUE_ENABLED', {default:false});
const title = {
  en:{rain:'Rain forecast: review irrigation',due:'Irrigation plan needs review',review:'Daily crop water review',
    turn:'Upcoming shared water turn',reply:'Your advisor replied',question:'New farmer question'},
  ur:{rain:'بارش متوقع — آبپاشی کا جائزہ',due:'آبپاشی کا منصوبہ دیکھیں',review:'روزانہ پانی کا جائزہ',
    turn:'مشترکہ پانی کی اگلی باری',reply:'مشیر کا جواب',question:'کسان کا نیا سوال'},
};
const advice = {
  en:'Open ZaraiSaathi to review details. Weather-based estimates are not prescriptions: check your soil and consult your advisor before changing irrigation.',
  ur:'تفصیل کے لیے زرعی ساتھی کھولیں۔ موسم کا تخمینہ حتمی مشورہ نہیں: آبپاشی بدلنے سے پہلے مٹی چیک کریں اور مشیر سے رجوع کریں۔',
};

async function activeAccount(uid, role) {
  const profile = (await db.collection('users').doc(uid).get()).data();
  if (!profile || profile.status !== 'active' || (role && profile.role !== role)) return null;
  try {
    const user = await getAuth().getUser(uid);
    return user.emailVerified && !user.disabled ? user : null;
  } catch (error) {
    if (error.code === 'auth/user-not-found') return null;
    throw error;
  }
}

// Atomic, deterministic IDs deduplicate scheduler retries and trigger retries.
// The mail queue contains only generic prompts, not question/farm information.
async function publish(uid, id, data, auth, allowEmail) {
  const ref = db.collection('users').doc(uid).collection('water_alerts').doc(id);
  const settings = db.collection('water_preferences').doc(uid);
  const mailId = createHash('sha256').update(uid + ':' + id).digest('hex');
  const mail = db.collection('mail').doc(mailId);
  await db.runTransaction(async tx => {
    const [current, pref] = await Promise.all([tx.get(ref),tx.get(settings)]);
    if (current.exists) return;
    const p = pref.data() || {};
    // Revocation between analysis and publishing must stop scheduled delivery.
    if (data.scheduled && p.enabled !== true) return;
    const lang = p.language === 'ur' ? 'ur' : 'en';
    tx.create(ref,{...data, read:false, createdAt:FieldValue.serverTimestamp()});
    if (allowEmail && p.email === true && auth.emailVerified && auth.email && emailQueue.value()) {
      tx.create(mail,{to:[auth.email],message:{
        subject:'ZaraiSaathi — '+title[lang][data.type],
        text:['reply','question'].includes(data.type)
          ? (lang==='ur' ? 'پیغام پڑھنے اور جواب دینے کے لیے زرعی ساتھی کھولیں۔' : 'Open ZaraiSaathi to read and respond to the conversation.')
          : advice[lang],
      }});
    }
  });
}

const weatherCache = new Map();
async function forecast(farm) {
  const url = engine.weatherUrl(farm);
  if (!url) return null;
  const key = url.toString();
  if (!weatherCache.has(key)) {
    weatherCache.set(key,(async () => {
      const response = await fetch(url,{signal:AbortSignal.timeout(15000)});
      if (!response.ok) throw Error('Weather provider unavailable');
      return engine.parseWeather(await response.json());
    })());
  }
  return weatherCache.get(key);
}

async function analyzeFarmer(uid, now) {
  const auth = await activeAccount(uid,'farmer');
  if (!auth) return;
  const [farms,crops,schedules,turns] = await Promise.all([
    db.collection('farms').where('userId','==',uid).get(),
    db.collection('crops').where('userId','==',uid).get(),
    db.collection('irrigation_schedules').where('userId','==',uid).get(),
    db.collection('users').doc(uid).collection('water_turns')
      .where('start','>=',Timestamp.fromDate(now))
      .where('start','<=',Timestamp.fromDate(new Date(now.getTime()+86400000))).get(),
  ]);
  const today = engine.pakistanDay(now), tomorrow = engine.nextPakistanDay(now);
  let emailed = false;
  for (const farmDoc of farms.docs) {
    const farm = farmDoc.data();
    const active = crops.docs.filter(c => c.data().farmId === farmDoc.id && c.data().stage !== 'harvested');
    if (!active.length) continue;
    const due = schedules.docs.some(s => {
      const data=s.data();
      return data.farmId === farmDoc.id && data.status === 'scheduled' &&
        data.date instanceof Timestamp && engine.pakistanDay(data.date.toDate()) <= tomorrow;
    });
    try {
      const days = await forecast(farm);
      if (!days) continue;
      if (days[0].date !== today) continue; // no advice from stale weather
      const type = engine.alertType(days,due);
      const estimates = active.map(c => ({
        cropId:c.id, cropType:c.data().type || "other", ...engine.balance(farm,c.data(),days),
      })).filter(v => Number.isFinite(v.litres)).slice(0,30);
      const important = type !== 'review';
      await publish(uid,`daily-${today}-${farmDoc.id}`,{
        scheduled:true,type,farmName:String(farm.name || '').slice(0,80),farmId:farmDoc.id,
        date:today,forecastRainMm:days.reduce((s,d)=>s+d.rain,0),estimates,
      },auth,important && !emailed);
      if (important) emailed = true;
    } catch (error) {
      logger.warn('Farm weather analysis unavailable', {kind:error.name});
    }
  }
  for (const doc of turns.docs) {
    if (doc.data().completed === true) continue;
    await publish(uid,`turn-${doc.id}-${today}`,{scheduled:true,type:'turn',
      date:today},auth,!emailed);
    emailed = true;
  }
}

// Daily 06:00 Pakistan time. Opt-in accounts only, paginated in batches.
exports.dailyWaterReview = onSchedule({
  schedule:'0 6 * * *',timeZone:'Asia/Karachi',timeoutSeconds:540,
  maxInstances:1,retryCount:1,
},async () => {
  weatherCache.clear();
  const now = new Date();
  let cursor;
  while (true) {
    let query = db.collection('water_preferences').where('enabled','==',true)
      .orderBy(FieldPath.documentId()).limit(40);
    if (cursor) query = query.startAfter(cursor);
    const page = await query.get();
    if (page.empty) break;
    for (let i=0;i<page.docs.length;i+=4) {
      const results=await Promise.allSettled(page.docs.slice(i,i+4).map(d=>analyzeFarmer(d.id,now)));
      for (const result of results) if (result.status==='rejected') logger.warn('Daily review failed');
    }
    cursor=page.docs.at(-1);
    if (page.size<40) break;
  }
  weatherCache.clear();
});

exports.notifyAdvisorQuestion = onDocumentCreated('advisor_requests/{id}',async event=>{
  const data=event.data?.data();
  if (!data || typeof data.advisorId!=='string') return;
  const profile = (await db.collection('users').doc(data.farmerId).get()).data();
  if (profile?.status !== 'active' || profile.advisorId !== data.advisorId) return;
  const auth=await activeAccount(data.advisorId,'advisor');
  if (auth) await publish(data.advisorId,'question-'+event.params.id,{type:'question',requestId:event.params.id},auth,true);
});
exports.notifyFarmerReply = onDocumentCreated('advisor_responses/{id}',async event=>{
  const data=event.data?.data();
  if (!data || typeof data.farmerId!=='string' || typeof data.requestId!=='string') return;
  const thread=(await db.collection('advisor_requests').doc(data.requestId).get()).data();
  if (!thread || thread.farmerId!==data.farmerId || thread.advisorId!==data.advisorId) return;
  // Legacy replies and current advisor messages notify the farmer. Farmer
  // follow-ups (including authorized facilitator messages) notify the advisor.
  const fromAdvisor = !data.createdBy || data.createdBy === thread.advisorId;
  const recipient = fromAdvisor ? thread.farmerId : thread.advisorId;
  const type = fromAdvisor ? 'reply' : 'question';
  const auth = await activeAccount(recipient, fromAdvisor ? 'farmer' : 'advisor');
  if (auth) await publish(recipient,type+'-'+event.params.id,{type,requestId:data.requestId},auth,true);
});
