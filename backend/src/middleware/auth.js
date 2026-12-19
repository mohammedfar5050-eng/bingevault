'use strict';
const jwt = require('jsonwebtoken');
const config = require('../config');
const { unauthorized } = require('../errors');

/** Verifies the `Authorization: Bearer <jwt>` header and sets req.userId. */
function requireAuth(req, _res, next) {
  const header = req.get('authorization') || '';
  const [scheme, token] = header.split(' ');
  if (scheme !== 'Bearer' || !token) return next(unauthorized());
  try {
    const payload = jwt.verify(token, config.jwtSecret);
    req.userId = payload.sub;
    return next();
  } catch {
    return next(unauthorized('Session expired, please sign in again'));
  }
}

function signToken(userId) {
  return jwt.sign({ sub: userId }, config.jwtSecret, { expiresIn: config.jwtExpiresIn });
}

module.exports = { requireAuth, signToken };
