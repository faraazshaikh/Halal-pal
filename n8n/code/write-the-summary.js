// The seven days before today. A week without any report sends no email.
const DAY = 24 * 60 * 60 * 1000;
const date = (daysAgo) => new Date(Date.now() - daysAgo * DAY).toISOString().slice(0, 10);
const week = new Set([1, 2, 3, 4, 5, 6, 7].map((n) => 'usage ' + date(n)));

const sums = {};
let events = 0;
for (const { json: row } of $input.all()) {
  if (!week.has(row.key)) continue;
  let counts;
  try {
    counts = JSON.parse(row.counts || '{}') ?? {};
  } catch (error) {
    continue;
  }
  events += Number(row.total) || 0;
  for (const [name, n] of Object.entries(counts)) {
    sums[name] = (sums[name] || 0) + (Number(n) || 0);
  }
}
if (events === 0) return [];

/** Takes one kind of count out of the sums, highest first. */
const take = (prefix) => {
  const found = [];
  for (const [name, n] of Object.entries(sums)) {
    if (name === prefix || name.startsWith(prefix + '|')) {
      found.push([name.slice(prefix.length).replace(/^\|/, ''), n]);
      delete sums[name];
    }
  }
  return found.sort((a, b) => b[1] - a[1]);
};
const total = (list) => list.reduce((sum, [, n]) => sum + n, 0);

const VERDICTS = {
  haram: 'Haram',
  mushbooh: 'Mushbooh',
  clear: 'No haram found, or a halal label',
  unreadable: "Can't read this list",
  unknown: 'No data',
};
const SCREENS = { List: 'History', HomePage: 'Home', Profile: 'Search' };

const verdicts = take('event|halal_verdict');
const searches = take('event|search');
const screens = take('event|tab').map(([name, n]) => [SCREENS[name] || name, n]);
const versions = take('report');
const others = take('event').map(([name, n]) => [name.replaceAll('|', ', '), n]);
if (sums.other) others.push(['more than can be counted one by one', sums.other]);

const lines = ['Products checked: ' + total(verdicts)];
const byName = Object.fromEntries(verdicts);
for (const [key, label] of Object.entries(VERDICTS)) {
  if (byName[key]) lines.push('  ' + label + ': ' + byName[key]);
}
lines.push('Searches: ' + total(searches));
const section = (title, list) => {
  if (list.length === 0) return;
  lines.push('', title);
  for (const [name, n] of list.slice(0, 10)) lines.push('  ' + name + ': ' + n);
  if (list.length > 10) lines.push('  and ' + (list.length - 10) + ' more');
};
section('Screens opened', screens);
section('App versions (reports received)', versions);
section('Other things people did', others);
lines.push(
  '',
  'From ' + date(7) + ' to ' + date(1) + '. Only from people who switched on',
  'anonymous statistics in the app. No names, places or barcodes are sent.',
);

const n = total(verdicts);
return [{
  json: {
    subject: 'Halal Pal: ' + n + (n === 1 ? ' product' : ' products') + ' checked last week',
    message: lines.join('\n'),
  },
}];
