// Tests the code of the workflow "Halal Pal - reports" outside n8n.
// Run it with: node --test n8n/test_code.js
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');

const code = (file) => fs.readFileSync(path.join(__dirname, 'code', file), 'utf8');

/** Runs a Code node: `input` is what the node before it gives. */
const run = (file, input, report) =>
  new Function('$input', '$', code(file))(
    { first: () => input[0], all: () => input },
    (node) => {
      assert.equal(node, 'Report in');
      return { first: () => ({ json: report }) };
    },
  );
const item = (json) => [{ json }];
const day = (daysAgo) =>
  'usage ' + new Date(Date.now() - daysAgo * 86400000).toISOString().slice(0, 10);

test('the exported workflow holds this code', () => {
  const workflow = JSON.parse(
    fs.readFileSync(path.join(__dirname, 'halalpal-report.workflow.json'), 'utf8'),
  );
  for (const [node, file] of [
    ['Under 20 this hour?', 'under-20-this-hour.js'],
    ['Add the report', 'add-the-report.js'],
    ['Write the summary', 'write-the-summary.js'],
  ]) {
    const { parameters } = workflow.nodes.find(({ name }) => name === node);
    assert.equal(parameters.jsCode.trim(), code(file).trim(), node);
  }
});

test('at most 20 crash emails an hour', () => {
  const file = 'under-20-this-hour.js';
  const key = 'crash ' + new Date().toISOString().slice(0, 13);
  assert.deepEqual(run(file, item({})), item({ key, total: 1 }));
  assert.equal(run(file, item({ key, total: 19 }))[0].json.total, 20);
  assert.deepEqual(run(file, item({ key, total: 20 })), []);
  // Another hour does not count.
  assert.equal(
    run(file, item({ key: 'crash 2026-01-01T00', total: 20 }))[0].json.total,
    1,
  );
});

test('a crash email is still sent when the table cannot be read', () => {
  const file = 'under-20-this-hour.js';
  for (const input of [item({ error: 'x' }), item({ body: { kind: 'crash' } }), []]) {
    assert.equal(run(file, input)[0].json.total, 1);
  }
});

const report = {
  body: {
    kind: 'usage',
    app: '1.3.0+1061',
    platform: 'android',
    events: [
      { e: 'halal_verdict', p: { verdict: 'haram' } },
      { e: 'halal_verdict', p: { verdict: 'haram' } },
      { e: 'tab', p: { name: 'List' } },
      { e: 'search', p: { c: '' } },
    ],
  },
};

test('reports of one day add up in one row', () => {
  const file = 'add-the-report.js';
  const first = run(file, item({}), report)[0].json;
  assert.equal(first.key, day(0));
  assert.equal(first.total, 4);
  assert.deepEqual(JSON.parse(first.counts), {
    'report|1.3.0+1061 android': 1,
    'event|halal_verdict|haram': 2,
    'event|tab|List': 1,
    'event|search': 1,
  });
  const second = run(file, item({ ...first, id: 1 }), report)[0].json;
  assert.equal(second.total, 8);
  assert.equal(JSON.parse(second.counts)['event|halal_verdict|haram'], 4);
});

test('a day is never erased, and empty reports change nothing', () => {
  const file = 'add-the-report.js';
  // The table could not be read.
  assert.deepEqual(run(file, item({ error: 'x' }), report), []);
  assert.deepEqual(run(file, item({ headers: {}, body: report.body }), report), []);
  // Nothing in it.
  for (const body of [{ kind: 'usage' }, { events: [] }, { events: 'abc' }, undefined]) {
    assert.deepEqual(run(file, item({}), { body }), []);
  }
});

test('strange reports are counted without harm', () => {
  const file = 'add-the-report.js';
  const events = [
    null, 5, 'x', { e: null }, { e: 'a', p: 'text' },
    { e: '__proto__', p: { a: '<b>http://evil.example/x?y=1</b>\nnew line' } },
  ];
  const { total, counts } = run(file, item({}), { body: { events } })[0].json;
  assert.equal(total, 6);
  // Nothing in the email can become a link.
  assert.doesNotMatch(Object.keys(JSON.parse(counts)).join(), /[:/.<>]/);
});

test('a flood of reports stays small', () => {
  const file = 'add-the-report.js';
  let row = {};
  for (let i = 0; i < 40; i++) {
    const events = Array.from({ length: 500 }, (_, n) => ({
      e: `flood${i}-${n}`,
      p: { x: 'y'.repeat(500) },
    }));
    row = run(file, item(row), { body: { app: 'v' + i, platform: 'p', events } })[0].json;
  }
  assert.equal(row.total, 40 * 200);
  assert.ok(Object.keys(JSON.parse(row.counts)).length <= 301);
  assert.ok(row.counts.length < 40000);
});

test('the summary covers the seven days before today', () => {
  const file = 'write-the-summary.js';
  const row = (daysAgo, total, counts) =>
    item({ key: day(daysAgo), total, counts: JSON.stringify(counts) })[0];
  const [{ json: email }] = run(file, [
    row(0, 9, { 'event|halal_verdict|haram': 9 }),
    row(1, 9, {
      'report|1.3.0+1061 android': 2,
      'event|halal_verdict|haram': 3,
      'event|halal_verdict|clear': 4,
      'event|search|scan': 1,
      'event|tab|List': 1,
    }),
    { json: { key: day(2), total: 1, counts: 'broken' } },
    row(7, 40, {
      'event|halal_verdict|haram': 1,
      'event|scan action|scanning': 29,
      'event|tab|Scan': 9,
      other: 1,
    }),
    row(8, 99, { 'event|halal_verdict|haram': 99 }),
  ]);
  assert.equal(email.subject, 'Halal Pal: 8 products checked last week');
  for (const line of [
    'Products checked: 8',
    '  Haram: 4',
    '  No haram found, or a halal label: 4',
    'Searches: 1',
    '  History: 1',
    '  1.3.0+1061 android: 2',
    '  scan action, scanning: 29',
    '  more than can be counted one by one: 1',
  ]) {
    assert.ok(email.message.split('\n').includes(line), line);
  }
});

test('a week without reports sends no email', () => {
  const file = 'write-the-summary.js';
  assert.deepEqual(run(file, item({})), []);
  assert.deepEqual(run(file, []), []);
  const old = { key: day(9), total: 5, counts: '{"event|tab|List":5}' };
  assert.deepEqual(run(file, item(old)), []);
});
