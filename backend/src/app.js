'use strict';
const express = require('express');
const cors = require('cors');
const morgan = require('morgan');
const config = require('./config');
const { openDatabase } = require('./db');
const { createRepositories } = require('./services/resources');
const schemas = require('./validation/schemas');
const { requireAuth } = require('./middleware/auth');
const { errorHandler, notFoundHandler } = require('./middleware/errorHandler');
const { authRouter } = require('./routes/auth');
const { resourceRouter } = require('./routes/resourceRouter');
const { syncRouter } = require('./routes/sync');

/** Builds the Express application. `dbFile` lets tests use an in-memory database. */
function createApp({ dbFile = config.dbFile } = {}) {
  const db = openDatabase(dbFile);
  const repos = createRepositories(db);
  const app = express();

  app.use(cors());
  app.use(express.json({ limit: '200kb' }));
  if (config.logRequests) app.use(morgan('dev'));

  app.get('/api/health', (_req, res) => res.json({ status: 'ok', time: new Date().toISOString() }));
  app.use('/api/auth', authRouter(db));
  app.use('/api/titles', requireAuth, resourceRouter(repos.titles, schemas.title));
  app.use('/api/sessions', requireAuth, resourceRouter(repos.sessions, schemas.session));
  app.use('/api/plans', requireAuth, resourceRouter(repos.plans, schemas.plan));
  app.use('/api/sync', requireAuth, syncRouter(repos));

  app.use(notFoundHandler);
  app.use(errorHandler);
  app.locals.db = db;
  return app;
}

module.exports = { createApp };
