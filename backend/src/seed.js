'use strict';
/**
 * Creates a demo account (demo@bingevault.app / demo12345) with sample data so
 * the app can be demonstrated immediately. Safe to run more than once.
 */
const crypto = require('node:crypto');
const bcrypt = require('bcryptjs');
const config = require('./config');
const { openDatabase } = require('./db');
const { createRepositories } = require('./services/resources');

const db = openDatabase(config.dbFile);
const repos = createRepositories(db);
const email = 'demo@bingevault.app';
let user = db.prepare('SELECT * FROM users WHERE email = ?').get(email);
if (!user) {
  const now = new Date().toISOString();
  user = { id: crypto.randomUUID() };
  db.prepare(`INSERT INTO users (id, name, email, password_hash, daily_goal_minutes, created_at, updated_at)
              VALUES (?, ?, ?, ?, ?, ?, ?)`)
    .run(user.id, 'Demo Viewer', email, bcrypt.hashSync('demo12345', 10), 120, now, now);
}

const day = (offset) => new Date(Date.now() + offset * 86400000).toISOString().slice(0, 10);
const titles = [
  { name: 'Severance', kind: 'series', status: 'watching', total_episodes: 19, watched_episodes: 12, episode_runtime: 50, platform: 'Apple TV+', genres: 'Drama, Mystery, Science-Fiction', tvmaze_id: 44933, rating: 5, poster_url: 'https://static.tvmaze.com/uploads/images/medium_portrait/548/1371406.jpg' },
  { name: 'The Bear', kind: 'series', status: 'watching', total_episodes: 38, watched_episodes: 9, episode_runtime: 35, platform: 'Disney+', genres: 'Drama, Comedy, Food', tvmaze_id: 54198, rating: 4, poster_url: 'https://static.tvmaze.com/uploads/images/medium_portrait/629/1574642.jpg' },
  { name: 'Arcane', kind: 'series', status: 'completed', total_episodes: 18, watched_episodes: 18, episode_runtime: 41, platform: 'Netflix', genres: 'Action, Anime, Fantasy', tvmaze_id: 55138, rating: 5, poster_url: 'https://static.tvmaze.com/uploads/images/medium_portrait/536/1340287.jpg' },
  { name: 'Shōgun', kind: 'series', status: 'planned', total_episodes: 10, watched_episodes: 0, episode_runtime: 59, platform: 'Disney+', genres: 'Drama, History, War', tvmaze_id: 37336, poster_url: 'https://static.tvmaze.com/uploads/images/medium_portrait/506/1265637.jpg' },
  { name: 'Dune: Part Two', kind: 'movie', status: 'planned', total_episodes: 1, watched_episodes: 0, episode_runtime: 166, platform: 'Max', genres: 'Science-Fiction, Adventure' },
];
if (repos.titles.list(user.id).length === 0) {
  const ids = titles.map((t) => repos.titles.create(user.id, { id: crypto.randomUUID(), ...t }).record.id);
  const moods = ['hyped', 'cozy', 'mind-blown', 'emotional', 'cozy', 'hyped'];
  [-6, -5, -3, -2, -1, 0].forEach((offset, i) => {
    repos.sessions.create(user.id, {
      id: crypto.randomUUID(), title_id: ids[i % 2], watched_on: day(offset), episodes: 2, minutes: 70 + i * 10, mood: moods[i], note: null,
    });
  });
  repos.plans.create(user.id, { id: crypto.randomUUID(), title_id: ids[0], start_date: day(0), minutes_per_day: 100, days_mask: 0b1111111, active: true });
  repos.plans.create(user.id, { id: crypto.randomUUID(), title_id: ids[3], start_date: day(3), minutes_per_day: 120, days_mask: 0b1100000, active: true });
}
console.log(`Demo account ready: ${email} / demo12345`);
