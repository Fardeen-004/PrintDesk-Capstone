'use strict';

const {test} = require('node:test');
const assert = require('node:assert/strict');

const P = require('../site/logic.js');

const base = {
  job: 'PD-201',
  category: 'Training notes',
  pages: '25'
};

const now = '2030-05-20T10:00:00.000Z';

test('monochrome 10 pages costs 20', () => {
  assert.equal(P.calculateCharge(10, 'monochrome'), 20);
});

test('colour 10 pages costs 80', () => {
  assert.equal(P.calculateCharge(10, 'colour'), 80);
});

test('monochrome 25 pages costs 50', () => {
  assert.equal(P.calculateCharge(25, 'monochrome'), 50);
});

test('colour 25 pages costs 200', () => {
  assert.equal(P.calculateCharge(25, 'colour'), 200);
});

test('rejects invalid printing mode', () => {
  assert.throws(
    () => P.calculateCharge(10, 'invalid'),
    /printing mode/
  );
});

test('registers priced monochrome job', () => {
  const records = P.register(
    [],
    {...base, printMode: 'monochrome'},
    '1',
    now
  );

  assert.equal(records[0].printMode, 'monochrome');
  assert.equal(records[0].estimatedCharge, 50);
});

test('registers priced colour job', () => {
  const records = P.register(
    [],
    {...base, printMode: 'colour'},
    '1',
    now
  );

  assert.equal(records[0].estimatedCharge, 200);
});

test('rejects invalid mode during registration', () => {
  assert.throws(
    () => P.register(
      [],
      {...base, printMode: 'invalid'},
      '1',
      now
    ),
    /printing mode/
  );
});

test('existing V1 job displays Not priced', () => {
  const oldRecord = {
    id: 'old-1',
    job: 'PD-101',
    category: 'Assignment',
    pages: 10,
    createdAt: now,
    status: 'pending'
  };

  assert.equal(P.formatCharge(oldRecord), 'Not priced');
});

test('completion preserves pricing', () => {
  const records = P.register(
    [],
    {...base, printMode: 'colour'},
    '1',
    now
  );

  const completed = P.complete(records, '1', now);

  assert.equal(completed[0].status, 'completed');
  assert.equal(completed[0].estimatedCharge, 200);
  assert.equal(completed[0].printMode, 'colour');
});

test('V1 and V2 jobs coexist', () => {
  const oldRecords = P.register([], base, '1', now);

  const records = P.register(
    oldRecords,
    {
      ...base,
      job: 'PD-202',
      printMode: 'monochrome'
    },
    '2',
    now
  );

  assert.equal(records.length, 2);
  assert.equal(P.formatCharge(records[0]), 'Not priced');
  assert.equal(P.formatCharge(records[1]), '₹50.00');
});

test('priced records survive JSON serialization', () => {
  const records = P.register(
    [],
    {...base, printMode: 'colour'},
    '1',
    now
  );

  const restored = JSON.parse(JSON.stringify(records));

  assert.equal(restored[0].estimatedCharge, 200);
  assert.equal(restored[0].printMode, 'colour');
});