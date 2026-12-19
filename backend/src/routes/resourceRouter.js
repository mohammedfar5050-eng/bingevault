'use strict';
const express = require('express');
const { validate, UUID_RE } = require('../validation/validator');
const { badRequest } = require('../errors');

/**
 * Generic REST router for one resource:
 *   GET    /            list (optional ?status=, ?q=, ?title_id=)
 *   GET    /:id         read one
 *   POST   /            create (client supplies a UUID; idempotent)
 *   PUT    /:id         full/partial update, optimistic concurrency via `version`
 *   DELETE /:id         soft delete
 */
function resourceRouter(repo, schema) {
  const router = express.Router();

  router.param('id', (req, _res, next, id) => {
    if (!UUID_RE.test(id)) return next(badRequest('id must be a UUID'));
    return next();
  });

  router.get('/', (req, res) => {
    const { status, q, title_id: titleId } = req.query;
    res.json({ items: repo.list(req.userId, { status, q, titleId }) });
  });

  router.get('/:id', (req, res) => {
    res.json(repo.get(req.userId, req.params.id));
  });

  router.post('/', (req, res) => {
    const data = validate(schema, req.body);
    const { record, created } = repo.create(req.userId, data);
    res.status(created ? 201 : 200).location(`${req.baseUrl}/${record.id}`).json(record);
  });

  router.put('/:id', (req, res) => {
    const { version, ...rest } = req.body || {};
    if (version !== undefined && !Number.isInteger(version)) throw badRequest('version must be an integer');
    const data = validate(schema, { ...rest, id: req.params.id }, { partial: true });
    delete data.id;
    const force = req.query.force === 'true';
    res.json(repo.update(req.userId, req.params.id, data, { baseVersion: version, force }));
  });

  router.delete('/:id', (req, res) => {
    repo.remove(req.userId, req.params.id);
    res.status(204).end();
  });

  return router;
}

module.exports = { resourceRouter };
