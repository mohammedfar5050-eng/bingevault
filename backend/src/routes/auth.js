'use strict';
const express = require('express');
const bcrypt = require('bcryptjs');
const crypto = require('node:crypto');
const config = require('../config');
const { validate } = require('../validation/validator');
const schemas = require('../validation/schemas');
const { requireAuth, signToken } = require('../middleware/auth');
const { HttpError, unauthorized, notFound } = require('../errors');

const publicUser = (u) => ({
  id: u.id,
  name: u.name,
  email: u.email,
  daily_goal_minutes: u.daily_goal_minutes,
  created_at: u.created_at,
});

function authRouter(db) {
  const router = express.Router();

  // POST /api/auth/register – create an account and return a token
  router.post('/register', async (req, res) => {
    const body = validate(schemas.register, req.body);
    const email = body.email.toLowerCase();
    if (db.prepare('SELECT 1 FROM users WHERE email = ?').get(email)) {
      throw new HttpError(409, 'EMAIL_TAKEN', 'An account with this email already exists', { email: 'already registered' });
    }
    const now = new Date().toISOString();
    const user = {
      id: crypto.randomUUID(),
      name: body.name,
      email,
      password_hash: await bcrypt.hash(body.password, config.bcryptRounds),
      daily_goal_minutes: 120,
      created_at: now,
      updated_at: now,
    };
    db.prepare(`INSERT INTO users (id, name, email, password_hash, daily_goal_minutes, created_at, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?)`)
      .run(user.id, user.name, user.email, user.password_hash, user.daily_goal_minutes, now, now);
    res.status(201).json({ token: signToken(user.id), user: publicUser(user) });
  });

  // POST /api/auth/login – exchange credentials for a token
  router.post('/login', async (req, res) => {
    const body = validate(schemas.login, req.body);
    const user = db.prepare('SELECT * FROM users WHERE email = ?').get(body.email.toLowerCase());
    // Same message for unknown email and wrong password: do not reveal which accounts exist.
    if (!user || !(await bcrypt.compare(body.password, user.password_hash))) {
      throw unauthorized('Email or password is incorrect');
    }
    res.json({ token: signToken(user.id), user: publicUser(user) });
  });

  // GET /api/auth/me – current profile
  router.get('/me', requireAuth, (req, res) => {
    const user = db.prepare('SELECT * FROM users WHERE id = ?').get(req.userId);
    if (!user) throw notFound('Account no longer exists');
    res.json({ user: publicUser(user) });
  });

  // PUT /api/auth/me – update name / daily viewing goal
  router.put('/me', requireAuth, (req, res) => {
    const body = validate(schemas.profile, req.body, { partial: true });
    const user = db.prepare('SELECT * FROM users WHERE id = ?').get(req.userId);
    if (!user) throw notFound('Account no longer exists');
    const next = { ...user, ...body, updated_at: new Date().toISOString() };
    db.prepare('UPDATE users SET name = ?, daily_goal_minutes = ?, updated_at = ? WHERE id = ?')
      .run(next.name, next.daily_goal_minutes, next.updated_at, req.userId);
    res.json({ user: publicUser(next) });
  });

  // DELETE /api/auth/me – delete the account and all of its data
  router.delete('/me', requireAuth, (req, res) => {
    db.prepare('DELETE FROM users WHERE id = ?').run(req.userId);
    res.status(204).end();
  });

  return router;
}

module.exports = { authRouter };
