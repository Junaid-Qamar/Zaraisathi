const {test} = require('node:test');
const assert = require('node:assert/strict');
const {weatherUrl,parseWeather,balance,pakistanDay,nextPakistanDay,alertType} = require('./water_engine');
const forecast = {daily:{time:['2026-12-28','2026-12-29','2026-12-30'],
  precipitation_sum:[0,4,0],et0_fao_evapotranspiration:[3,4,5]}};
const farm={latitude:31.525555,longitude:74.344444,area:2,unit:'acre'};
const crop={type:'wheat',stage:'vegetative',area:1};

test('weather queries contain only rounded geographic grid and public weather variables',()=>{
  const url=weatherUrl(farm);
  assert.equal(url.hostname,'api.open-meteo.com');
  assert.equal(url.searchParams.get('latitude'),'31.53');
  assert.equal(url.searchParams.get('longitude'),'74.34');
  assert.equal(url.searchParams.get('timezone'),'Asia/Karachi');
  assert.equal(weatherUrl({...farm,latitude:91}),null);
});
test('same farm and growth-stage coefficient gives transparent net demand',()=>{
  const days=parseWeather(forecast);
  const result=balance(farm,crop,days);
  assert.equal(result.litres,Math.round((12*.85-2)*4046.86));
  assert.equal(balance(farm,{...crop,type:'rice'},days),null);
  assert.equal(balance(farm,{...crop,area:3},days),null);
  assert.equal(balance(farm,crop,days.map(d=>({...d,rain:100}))).litres,0);
});
test('missing and invalid data do not become zero rainfall or fabricated forecasts',()=>{
  assert.throws(()=>parseWeather({daily:{...forecast.daily,precipitation_sum:[0,null,0]}}));
  assert.throws(()=>parseWeather({daily:{...forecast.daily,time:['2026-12-28','2026-12-30','2026-12-31']}}));
});
test('alert review classification and date boundaries use Pakistan time',()=>{
  const days=parseWeather(forecast);
  assert.equal(alertType(days,true),'rain');
  assert.equal(alertType(days.map(d=>({...d,rain:0})),true),'due');
  assert.equal(alertType(days.map(d=>({...d,rain:0})),false),'review');
  const date=new Date('2026-12-27T20:00:00Z');
  assert.equal(pakistanDay(date),'2026-12-28');
  assert.equal(nextPakistanDay(date),'2026-12-29');
});
