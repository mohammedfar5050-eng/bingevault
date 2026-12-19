'use strict';
const { ResourceRepository } = require('./resourceRepository');

/** Builds the three syncable repositories with their business rules. */
function createRepositories(db) {
  return {
    titles: new ResourceRepository(db, {
      table: 'titles',
      columns: ['tvmaze_id', 'name', 'kind', 'status', 'total_episodes', 'watched_episodes',
        'episode_runtime', 'rating', 'platform', 'genres', 'poster_url', 'notes'],
      defaults: { watched_episodes: 0 },
      crossCheck: (t) => {
        const watched = t.watched_episodes ?? 0;
        if (t.kind === 'movie' && t.total_episodes !== 1) return { total_episodes: 'a movie has exactly 1 part' };
        if (watched > t.total_episodes) return { watched_episodes: 'watched episodes cannot exceed total episodes' };
        if (t.status === 'completed' && watched !== t.total_episodes) {
          return { status: 'a completed title must have every episode watched' };
        }
        return null;
      },
    }),
    sessions: new ResourceRepository(db, {
      table: 'sessions',
      columns: ['title_id', 'watched_on', 'episodes', 'minutes', 'mood', 'note'],
      defaults: { episodes: 0 },
      crossCheck: (s) => {
        // Allow one day of slack: the phone's local date can be ahead of UTC.
        const latest = new Date(Date.now() + 24 * 3600 * 1000).toISOString().slice(0, 10);
        return s.watched_on > latest ? { watched_on: 'a watch session cannot be in the future' } : null;
      },
    }),
    plans: new ResourceRepository(db, {
      table: 'plans',
      columns: ['title_id', 'start_date', 'minutes_per_day', 'days_mask', 'active'],
      booleans: ['active'],
      defaults: { active: true },
    }),
  };
}

module.exports = { createRepositories };
