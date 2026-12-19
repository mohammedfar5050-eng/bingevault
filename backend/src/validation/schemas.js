'use strict';

/** Field rules for each resource; shared by REST routes and the sync endpoint. */
const STATUSES = ['planned', 'watching', 'completed', 'dropped'];
const MOODS = ['hyped', 'cozy', 'emotional', 'mind-blown', 'meh'];
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;

const register = {
  name: { type: 'string', required: true, min: 2, max: 60 },
  email: { type: 'string', required: true, max: 120, pattern: EMAIL, patternMessage: 'email is not a valid address' },
  password: { type: 'string', required: true, min: 8, max: 128 },
};

const login = {
  email: { type: 'string', required: true, max: 120 },
  password: { type: 'string', required: true, min: 1, max: 128 },
};

const profile = {
  name: { type: 'string', min: 2, max: 60 },
  daily_goal_minutes: { type: 'int', min: 10, max: 1440 },
};

const title = {
  id: { type: 'uuid', required: true },
  tvmaze_id: { type: 'int', min: 1, nullable: true },
  name: { type: 'string', required: true, min: 1, max: 120 },
  kind: { type: 'enum', required: true, values: ['series', 'movie'] },
  status: { type: 'enum', required: true, values: STATUSES },
  total_episodes: { type: 'int', required: true, min: 1, max: 5000 },
  watched_episodes: { type: 'int', min: 0, max: 5000 },
  episode_runtime: { type: 'int', required: true, min: 1, max: 600 },
  rating: { type: 'int', min: 1, max: 5, nullable: true },
  platform: { type: 'string', max: 40, nullable: true },
  genres: { type: 'string', max: 200, nullable: true },
  poster_url: { type: 'string', max: 500, nullable: true },
  notes: { type: 'string', max: 1000, nullable: true },
};

const session = {
  id: { type: 'uuid', required: true },
  title_id: { type: 'uuid', required: true },
  watched_on: { type: 'date', required: true },
  episodes: { type: 'int', min: 0, max: 100 },
  minutes: { type: 'int', required: true, min: 1, max: 1440 },
  mood: { type: 'enum', values: MOODS, nullable: true },
  note: { type: 'string', max: 500, nullable: true },
};

const plan = {
  id: { type: 'uuid', required: true },
  title_id: { type: 'uuid', required: true },
  start_date: { type: 'date', required: true },
  minutes_per_day: { type: 'int', required: true, min: 10, max: 720 },
  days_mask: { type: 'int', required: true, min: 1, max: 127 },
  active: { type: 'bool' },
};

module.exports = { register, login, profile, title, session, plan, STATUSES, MOODS };
