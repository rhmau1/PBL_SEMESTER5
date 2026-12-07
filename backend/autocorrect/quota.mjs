import { createHash, randomBytes } from 'node:crypto';
import { DatabaseSync } from 'node:sqlite';

const hashSubject = subject => createHash('sha256').update(subject).digest('hex');

export function openQuota(path, dailyLimit) {
  const db = new DatabaseSync(path);
  db.exec(`
    PRAGMA busy_timeout = 5000;
    PRAGMA journal_mode = WAL;
    CREATE TABLE IF NOT EXISTS calls (account TEXT NOT NULL, time INTEGER NOT NULL);
    CREATE INDEX IF NOT EXISTS calls_time ON calls(time);
    CREATE INDEX IF NOT EXISTS calls_account_time ON calls(account, time);
    CREATE TABLE IF NOT EXISTS installations (token_hash TEXT PRIMARY KEY);
  `);
  const prune = db.prepare('DELETE FROM calls WHERE time < ?');
  const recent = db.prepare('SELECT count(*) AS count, min(time) AS first FROM calls WHERE account = ? AND time > ?');
  const total = db.prepare('SELECT count(*) AS count FROM calls WHERE time >= ?');
  const insert = db.prepare('INSERT INTO calls (account, time) VALUES (?, ?)');
  const register = db.prepare('INSERT INTO installations (token_hash) VALUES (?)');
  const findInstallation = db.prepare('SELECT 1 FROM installations WHERE token_hash = ?');

  return {
    close: () => db.close(),
    createInstallation() {
      const token = randomBytes(32).toString('base64url');
      register.run(hashSubject(token));
      return token;
    },
    hasInstallation(token) {
      return findInstallation.get(hashSubject(token)) !== undefined;
    },
    reserve(subject, now = Math.floor(Date.now() / 1000)) {
      const account = hashSubject(subject);
      const today = now - now % 86400;
      db.exec('BEGIN IMMEDIATE');
      try {
        prune.run(today - 86400);
        const minute = recent.get(account, now - 60);
        const hour = recent.get(account, now - 3600);
        const retryAfter = Math.max(
          0,
          minute.count >= 3 ? minute.first + 60 - now : 0,
          hour.count >= 30 ? hour.first + 3600 - now : 0,
          total.get(today).count >= dailyLimit ? today + 86400 - now : 0,
        );
        if (retryAfter === 0) insert.run(account, now);
        db.exec('COMMIT');
        return retryAfter;
      } catch (error) {
        db.exec('ROLLBACK');
        throw error;
      }
    },
  };
}
