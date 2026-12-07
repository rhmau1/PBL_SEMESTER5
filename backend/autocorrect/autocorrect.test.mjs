import assert from 'node:assert/strict';
import { test } from 'node:test';
import { parseCorrection } from './completion.mjs';
import { openQuota } from './quota.mjs';

test('returns normalized suggestions only when main would show them', () => {
  const result = (status, suggestions, input) =>
    parseCorrection(JSON.stringify({ status, suggestions }), input);
  assert.deepEqual(result('corrected', [' saya  makan bayam ', 'SAYA MAKAN BAYAM'], 'SAYAMAKANBAYAE'), {
    status: 'corrected', suggestions: ['SAYA MAKAN BAYAM'],
  });
  assert.deepEqual(result('already_valid', [], 'BAYAM'), { status: 'already_valid', suggestions: [] });
  assert.deepEqual(result('no_match', [], 'XQZPMK'), { status: 'no_match', suggestions: [] });
  assert.deepEqual(result('corrected', ['BAYAM'], 'BAYAM'), { status: 'no_match', suggestions: [] });
});

test('quota allows three per rolling minute and thirty per rolling hour', () => {
  const quota = openQuota(':memory:', 250);
  try {
    const first = quota.createInstallation();
    const second = quota.createInstallation();
    assert.notEqual(first, second);
    assert.equal(quota.hasInstallation(first), true);
    assert.equal(quota.hasInstallation(second), true);
    assert.equal(quota.hasInstallation('unknown'), false);
    const now = 86400;
    for (let minute = 0; minute < 10; minute++) {
      const time = now + minute * 60;
      for (let call = 0; call < 3; call++) assert.equal(quota.reserve(first, time), 0);
      assert.equal(quota.reserve(first, time + 1), minute === 9 ? 3059 : 59);
    }
    assert.equal(quota.reserve(first, now + 600), 3000);
    assert.equal(quota.reserve(second, now + 600), 0);
    assert.equal(quota.reserve(first, now + 3600), 0);
  } finally {
    quota.close();
  }
});

test('all installations share a limit of 250 calls per UTC day', () => {
  const quota = openQuota(':memory:', 250);
  try {
    const lastMinute = 86400 - 60;
    for (let call = 0; call < 250; call++) {
      assert.equal(quota.reserve(quota.createInstallation(), lastMinute), 0);
    }
    const next = quota.createInstallation();
    assert.equal(quota.reserve(next, lastMinute), 60);
    assert.equal(quota.reserve(next, 86400), 0);
  } finally {
    quota.close();
  }
});
