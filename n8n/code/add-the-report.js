// One row a day holds all counts. It cannot grow without limit: at most 300
// different things are counted, everything after that is counted as "other".
const key = 'usage ' + new Date().toISOString().slice(0, 10);
const row = $input.first()?.json ?? {};
// No row yet is fine. Anything else that is not today's row means that the
// table could not be read: skip this report, or it would erase the day.
if (Object.keys(row).length > 0 && row.key !== key) return [];

const body = $('Report in').first().json.body ?? {};
const events = Array.isArray(body.events) ? body.events.slice(0, 200) : [];
if (events.length === 0) return [];

// The text comes from outside and ends up in an email: keep letters and digits
// only, so that it cannot hold a link.
const clean = (value, max, not = /[^\w -]/g) =>
  String(value ?? '').replace(not, '').trim().slice(0, max);

let counts = {};
try {
  counts = JSON.parse(row.counts || '{}') ?? {};
} catch (error) {
  counts = {};
}
let different = Object.keys(counts).length;
const add = (name) => {
  let target = name;
  if (!Object.hasOwn(counts, name)) {
    if (different >= 300) target = 'other';
    else different += 1;
  }
  counts[target] = (counts[target] || 0) + 1;
};

add('report|' + clean(body.app, 20, /[^\d.+]/g) + ' ' + clean(body.platform, 15));
for (const event of events) {
  const details = event?.p && typeof event.p === 'object'
    ? Object.values(event.p).slice(0, 5).map((v) => clean(v, 40)).filter(Boolean).join('/')
    : '';
  add('event|' + (clean(event?.e, 40) || '?') + (details ? '|' + details : ''));
}
return [{
  json: {
    key,
    total: (Number(row.total) || 0) + events.length,
    counts: JSON.stringify(counts),
  },
}];
