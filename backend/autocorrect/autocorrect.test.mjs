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

test('quota enforces cooldown, rolling hour and shared UTC limit', () => {
  const quota = openQuota(':memory:', 16);
  try {
    const first = quota.createInstallation();
    const second = quota.createInstallation();
    assert.notEqual(first, second);
    assert.equal(quota.hasInstallation(first), true);
    assert.equal(quota.hasInstallation(second), true);
    assert.equal(quota.hasInstallation('unknown'), false);
    const now = 86400;
    assert.equal(quota.reserve(first, now), 0);
    assert.equal(quota.reserve(first, now + 20), 40);
    for (let i = 1; i < 15; i++) assert.equal(quota.reserve(first, now + i * 60), 0);
    assert.equal(quota.reserve(first, now + 900), 2700);
    assert.equal(quota.reserve(second, now + 900), 0);
    assert.equal(quota.reserve(quota.createInstallation(), now + 900), 85500);
    assert.equal(quota.reserve(second, now + 86400), 0);
  } finally {
    quota.close();
  }
});
