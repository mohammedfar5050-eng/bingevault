'use strict';
const { DatabaseSync } = require('node:sqlite');
const fs = require('node:fs');
const path = require('node:path');

/**
 * Opens (and if needed creates) the SQLite database.
 *
 * Every syncable table shares four sync columns:
 *   version     – incremented on each server-side write; used for optimistic
 *                 concurrency (a stale version => HTTP 409 Conflict)
 *   created_at  – ISO timestamp, set once
 *   updated_at  – ISO timestamp set by the server on every write; the client
 *                 uses it as the cursor for delta sync
 *   deleted     – soft-delete flag so other devices learn about deletions
 */
function openDatabase(file) {
  if (file !== ':memory:') fs.mkdirSync(path.dirname(file), { recursive: true });
  const db = new DatabaseSync(file);
  db.exec('PRAGMA journal_mode = WAL; PRAGMA foreign_keys = ON;');
  db.exec(`
    CREATE TABLE IF NOT EXISTS users (
      id                 TEXT PRIMARY KEY,
      name               TEXT NOT NULL,
      email              TEXT NOT NULL UNIQUE COLLATE NOCASE,
      password_hash      TEXT NOT NULL,
      daily_goal_minutes INTEGER NOT NULL DEFAULT 120,
      created_at         TEXT NOT NULL,
      updated_at         TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS titles (
      id               TEXT PRIMARY KEY,
      user_id          TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      tvmaze_id        INTEGER,
      name             TEXT NOT NULL,
      kind             TEXT NOT NULL CHECK (kind IN ('series','movie')),
      status           TEXT NOT NULL CHECK (status IN ('planned','watching','completed','dropped')),
      total_episodes   INTEGER NOT NULL,
      watched_episodes INTEGER NOT NULL DEFAULT 0,
      episode_runtime  INTEGER NOT NULL,
      rating           INTEGER,
      platform         TEXT,
      genres           TEXT,
      poster_url       TEXT,
      notes            TEXT,
      version          INTEGER NOT NULL DEFAULT 1,
      created_at       TEXT NOT NULL,
      updated_at       TEXT NOT NULL,
      deleted          INTEGER NOT NULL DEFAULT 0
    );
    CREATE INDEX IF NOT EXISTS idx_titles_user_updated ON titles(user_id, updated_at);

    CREATE TABLE IF NOT EXISTS sessions (
      id          TEXT PRIMARY KEY,
      user_id     TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      title_id    TEXT NOT NULL,
      watched_on  TEXT NOT NULL,
      episodes    INTEGER NOT NULL DEFAULT 0,
      minutes     INTEGER NOT NULL,
      mood        TEXT,
      note        TEXT,
      version     INTEGER NOT NULL DEFAULT 1,
      created_at  TEXT NOT NULL,
      updated_at  TEXT NOT NULL,
      deleted     INTEGER NOT NULL DEFAULT 0
    );
    CREATE INDEX IF NOT EXISTS idx_sessions_user_updated ON sessions(user_id, updated_at);

    CREATE TABLE IF NOT EXISTS plans (
      id              TEXT PRIMARY KEY,
      user_id         TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      title_id        TEXT NOT NULL,
      start_date      TEXT NOT NULL,
      minutes_per_day INTEGER NOT NULL,
      days_mask       INTEGER NOT NULL,
      active          INTEGER NOT NULL DEFAULT 1,
      version         INTEGER NOT NULL DEFAULT 1,
      created_at      TEXT NOT NULL,
      updated_at      TEXT NOT NULL,
      deleted         INTEGER NOT NULL DEFAULT 0
    );
    CREATE INDEX IF NOT EXISTS idx_plans_user_updated ON plans(user_id, updated_at);
  `);
  return db;
}

module.exports = { openDatabase };
