'use strict';
process.env.NODE_ENV = 'test';
process.env.BCRYPT_ROUNDS = '4';

const { test, describe, before } = require('node:test');
const assert = require('node:assert/strict');
const crypto = require('node:crypto');
const request = require('supertest');
const { createApp } = require('../src/app');

const app = createApp({ dbFile: ':memory:' });
let token;
const auth = () => ({ Authorization: `Bearer ${token}` });

const newTitle = (overrides = {}) => ({
  id: crypto.randomUUID(),
  name: 'Severance',
  kind: 'series',
  status: 'watching',
  total_episodes: 19,
  watched_episodes: 3,
  episode_runtime: 50,
  platform: 'Apple TV+',
  rating: null,
  ...overrides,
});

describe('BingeVault API', () => {
  before(async () => {
    const res = await request(app).post('/api/auth/register')
      .send({ name: 'Test User', email: 'test@example.com', password: 'password123' });
    assert.equal(res.status, 201);
    token = res.body.token;
  });

  describe('auth', () => {
    test('rejects duplicate registration', async () => {
      const res = await request(app).post('/api/auth/register')
        .send({ name: 'Other', email: 'TEST@example.com', password: 'password123' });
      assert.equal(res.status, 409);
      assert.equal(res.body.error.code, 'EMAIL_TAKEN');
    });

    test('rejects a wrong password with a generic message', async () => {
      const res = await request(app).post('/api/auth/login')
        .send({ email: 'test@example.com', password: 'wrong-password' });
      assert.equal(res.status, 401);
      assert.equal(res.body.error.message, 'Email or password is incorrect');
    });

    test('logs in and returns the profile', async () => {
      const res = await request(app).post('/api/auth/login')
        .send({ email: 'test@example.com', password: 'password123' });
      assert.equal(res.status, 200);
      assert.ok(res.body.token);
      assert.equal(res.body.user.name, 'Test User');
      assert.equal(res.body.user.password_hash, undefined);
    });

    test('updates the daily goal with PUT /me', async () => {
      const res = await request(app).put('/api/auth/me').set(auth()).send({ daily_goal_minutes: 90 });
      assert.equal(res.status, 200);
      assert.equal(res.body.user.daily_goal_minutes, 90);
    });

    test('blocks protected routes without a token', async () => {
      const res = await request(app).get('/api/titles');
      assert.equal(res.status, 401);
    });
  });

  describe('titles CRUD', () => {
    test('creates, reads, updates and deletes a title', async () => {
      const t = newTitle();
      const created = await request(app).post('/api/titles').set(auth()).send(t);
      assert.equal(created.status, 201);
      assert.equal(created.body.version, 1);

      const read = await request(app).get(`/api/titles/${t.id}`).set(auth());
      assert.equal(read.status, 200);
      assert.equal(read.body.name, 'Severance');

      const updated = await request(app).put(`/api/titles/${t.id}`).set(auth())
        .send({ watched_episodes: 10, version: 1 });
      assert.equal(updated.status, 200);
      assert.equal(updated.body.watched_episodes, 10);
      assert.equal(updated.body.version, 2);

      const list = await request(app).get('/api/titles?q=sever').set(auth());
      assert.equal(list.body.items.length, 1);

      const del = await request(app).delete(`/api/titles/${t.id}`).set(auth());
      assert.equal(del.status, 204);
      const gone = await request(app).get(`/api/titles/${t.id}`).set(auth());
      assert.equal(gone.status, 404);
    });

    test('validates fields and business rules', async () => {
      const bad = await request(app).post('/api/titles').set(auth())
        .send(newTitle({ name: '', episode_runtime: 0, status: 'binging' }));
      assert.equal(bad.status, 400);
      assert.ok(bad.body.error.details.name);
      assert.ok(bad.body.error.details.episode_runtime);
      assert.ok(bad.body.error.details.status);

      const tooMany = await request(app).post('/api/titles').set(auth())
        .send(newTitle({ watched_episodes: 50 }));
      assert.equal(tooMany.status, 400);
      assert.ok(tooMany.body.error.details.watched_episodes);
    });

    test('omitted optional fields fall back to defaults (regression: was HTTP 500)', async () => {
      const id = crypto.randomUUID();
      const res = await request(app).post('/api/titles').set(auth())
        .send({ id, name: 'Dark', kind: 'series', status: 'planned', total_episodes: 26, episode_runtime: 55 });
      assert.equal(res.status, 201);
      assert.equal(res.body.watched_episodes, 0);
      const plan = await request(app).post('/api/plans').set(auth())
        .send({ id: crypto.randomUUID(), title_id: id, start_date: '2026-12-20', minutes_per_day: 60, days_mask: 1 });
      assert.equal(plan.status, 201);
      assert.equal(plan.body.active, true);
    });

    test('repeating a create with the same id is idempotent', async () => {
      const t = newTitle();
      const first = await request(app).post('/api/titles').set(auth()).send(t);
      const retry = await request(app).post('/api/titles').set(auth()).send(t);
      assert.equal(first.status, 201);
      assert.equal(retry.status, 200);
      assert.equal(retry.body.id, t.id);
    });

    test('returns 409 with the server copy when the version is stale', async () => {
      const t = newTitle();
      await request(app).post('/api/titles').set(auth()).send(t);
      await request(app).put(`/api/titles/${t.id}`).set(auth()).send({ watched_episodes: 5, version: 1 });
      const stale = await request(app).put(`/api/titles/${t.id}`).set(auth()).send({ watched_episodes: 4, version: 1 });
      assert.equal(stale.status, 409);
      assert.equal(stale.body.error.details.server.watched_episodes, 5);

      const forced = await request(app).put(`/api/titles/${t.id}?force=true`).set(auth())
        .send({ watched_episodes: 4, version: 1 });
      assert.equal(forced.status, 200);
      assert.equal(forced.body.watched_episodes, 4);
      assert.equal(forced.body.version, 3);
    });

    test('rejects malformed JSON and bad ids', async () => {
      const malformed = await request(app).post('/api/titles').set(auth())
        .set('content-type', 'application/json').send('{"name":');
      assert.equal(malformed.status, 400);
      const badId = await request(app).get('/api/titles/not-a-uuid').set(auth());
      assert.equal(badId.status, 400);
    });
  });

  describe('sessions and plans', () => {
    test('creates a watch session and a binge plan', async () => {
      const t = newTitle();
      await request(app).post('/api/titles').set(auth()).send(t);
      const s = await request(app).post('/api/sessions').set(auth()).send({
        id: crypto.randomUUID(), title_id: t.id, watched_on: '2026-12-01', episodes: 2, minutes: 100, mood: 'hyped',
      });
      assert.equal(s.status, 201);

      const future = await request(app).post('/api/sessions').set(auth()).send({
        id: crypto.randomUUID(), title_id: t.id, watched_on: '2999-01-01', minutes: 30,
      });
      assert.equal(future.status, 400);

      const p = await request(app).post('/api/plans').set(auth()).send({
        id: crypto.randomUUID(), title_id: t.id, start_date: '2026-12-20', minutes_per_day: 90, days_mask: 0b1100000, active: true,
      });
      assert.equal(p.status, 201);
      assert.equal(p.body.active, true);

      const sessions = await request(app).get(`/api/sessions?title_id=${t.id}`).set(auth());
      assert.equal(sessions.body.items.length, 1);
    });
  });

  describe('delta sync', () => {
    test('returns only changes after `since`, including deletions', async () => {
      const first = await request(app).get('/api/sync/changes').set(auth());
      assert.equal(first.status, 200);
      const since = first.body.serverTime;

      const t = newTitle({ name: 'The Bear' });
      await request(app).post('/api/titles').set(auth()).send(t);
      await request(app).delete(`/api/titles/${t.id}`).set(auth());

      const delta = await request(app).get(`/api/sync/changes?since=${encodeURIComponent(since)}`).set(auth());
      assert.equal(delta.body.titles.length, 1);
      assert.equal(delta.body.titles[0].id, t.id);
      assert.equal(delta.body.titles[0].deleted, true);
    });

    test('isolates data between users', async () => {
      const other = await request(app).post('/api/auth/register')
        .send({ name: 'Other User', email: 'other@example.com', password: 'password123' });
      const snapshot = await request(app).get('/api/sync/changes')
        .set({ Authorization: `Bearer ${other.body.token}` });
      assert.equal(snapshot.body.titles.length, 0);
    });
  });
});
