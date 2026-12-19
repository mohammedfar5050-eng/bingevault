'use strict';
const express = require('express');
const { badRequest } = require('../errors');

/**
 * GET /api/sync/changes?since=<ISO timestamp>
 * Returns every title, session and plan changed after `since` (including
 * soft-deleted ones) plus `serverTime`, which the client stores and sends
 * as `since` next time. Without `since` it returns a full snapshot.
 */
function syncRouter(repos) {
  const router = express.Router();
  router.get('/changes', (req, res) => {
    const { since } = req.query;
    if (since !== undefined && Number.isNaN(Date.parse(since))) {
      throw badRequest('since must be an ISO-8601 timestamp');
    }
    // Take the timestamp *before* reading so nothing written during the read is skipped next time.
    const serverTime = new Date().toISOString();
    res.json({
      serverTime,
      titles: repos.titles.changesSince(req.userId, since),
      sessions: repos.sessions.changesSince(req.userId, since),
      plans: repos.plans.changesSince(req.userId, since),
    });
  });
  return router;
}

module.exports = { syncRouter };
