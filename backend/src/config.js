'use strict';
const path = require('node:path');

/**
 * Central configuration. Every value can be overridden with an environment
 * variable so the same code runs locally, in tests and on a cloud host.
 */
module.exports = {
  port: Number(process.env.PORT || 4000),
  dbFile: process.env.DB_FILE || path.join(__dirname, '..', 'data', 'bingevault.db'),
  jwtSecret: process.env.JWT_SECRET || 'dev-only-secret-change-me',
  jwtExpiresIn: process.env.JWT_EXPIRES_IN || '30d',
  bcryptRounds: Number(process.env.BCRYPT_ROUNDS || 10),
  logRequests: process.env.NODE_ENV !== 'test',
};
