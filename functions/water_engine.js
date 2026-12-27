// Keep these conservative, illustrative coefficients aligned with
// WeatherWaterBalance. They are NOT locally validated irrigation prescriptions.
const coefficients = {
  wheat: [.4,.5,.85,1.15,.55], maize: [.3,.45,.85,1.2,.6],
  cotton: [.35,.5,.9,1.15,.65], sugarcane: [.4,.55,.95,1.2,.75],
  potato: [.5,.6,.9,1.15,.75],
};
const stageIndex = ['sowing','germination','vegetative','flowering','maturity'];
const areaFactor = {acre:4046.86, kanal:4046.86/8, marla:4046.86/160,
  squareFoot:4046.86/43560, squareMeter:1, hectare:10000};
const numeric = value => typeof value === 'number' && Number.isFinite(value);

function weatherUrl(farm) {
  if (!numeric(farm.latitude) || !numeric(farm.longitude) ||
      Math.abs(farm.latitude) > 90 || Math.abs(farm.longitude) > 180) return null;
  const url = new URL('https://api.open-meteo.com/v1/forecast');
  url.search = new URLSearchParams({
    latitude:farm.latitude.toFixed(2), longitude:farm.longitude.toFixed(2),
    daily:'precipitation_sum,et0_fao_evapotranspiration',
    timezone:'Asia/Karachi', forecast_days:'3',
  }).toString();
  return url;
}
function parseWeather(json) {
  const {time, precipitation_sum: rain, et0_fao_evapotranspiration: et} = json.daily || {};
  if (![time,rain,et].every(a => Array.isArray(a) && a.length >= 3)) throw Error('Forecast incomplete');
  return [0,1,2].map(i => {
    if (typeof time[i] !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(time[i]) ||
      !numeric(rain[i]) || !numeric(et[i]) || rain[i] < 0 || et[i] < 0) throw Error('Invalid forecast');
    if (i && Date.parse(time[i])-Date.parse(time[i-1]) !== 86400000) throw Error('Invalid dates');
    return {date:time[i], rain:rain[i], et0:et[i]};
  });
}
function balance(farm, crop, days) {
  const kc = coefficients[crop.type]?.[stageIndex.indexOf(crop.stage)];
  const factor = areaFactor[farm.unit];
  if (!numeric(kc) || !numeric(factor) || !numeric(farm.area) || farm.area <= 0 ||
    !numeric(crop.area) || crop.area <= 0 || crop.area > farm.area || days.length < 3) return null;
  const et = days.slice(0,3).reduce((s,d) => s+d.et0*kc,0);
  const rain = days.slice(0,3).reduce((s,d) => s+d.rain*.5,0);
  const net = Math.max(0,et-rain);
  return {cropEtMm:et, rainMm:rain, netMm:net, litres:Math.round(net*crop.area*factor)};
}
function pakistanDay(date) {
  return new Intl.DateTimeFormat('en-CA',{timeZone:'Asia/Karachi',year:'numeric',month:'2-digit',day:'2-digit'}).format(date);
}
function nextPakistanDay(date) {
  return pakistanDay(new Date(date.getTime() + 86400000));
}
function alertType(days, due) {
  if (days.some(d => d.rain >= 3)) return 'rain';
  if (due) return 'due';
  return 'review';
}
module.exports = {weatherUrl,parseWeather,balance,pakistanDay,nextPakistanDay,alertType};
