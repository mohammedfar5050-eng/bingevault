'use strict';
const { notFound, conflict, badRequest } = require('../errors');

/**
 * Data-access object for one syncable table (titles, sessions or plans).
 * Implements optimistic concurrency with a `version` column and soft
 * deletes so that offline clients can be brought up to date with
 * `changesSince()`.
 */
class ResourceRepository {
  /**
   * @param {import('node:sqlite').DatabaseSync} db
   * @param {{ table: string, columns: string[], booleans?: string[], defaults?: object, crossCheck?: Function }} def
   */
  constructor(db, def) {
    this.db = db;
    this.table = def.table;
    this.columns = def.columns; // writable business columns (excluding id/user_id/sync columns)
    this.booleans = new Set(def.booleans || []);
    this.crossCheck = def.crossCheck || (() => null);
    // Values for optional NOT NULL columns when a client omits them.
    this.defaults = def.defaults || {};
  }

  now() {
    return new Date().toISOString();
  }

  /** Converts a DB row into the JSON shape sent to clients. */
  toJson(row) {
    if (!row) return row;
    const out = { ...row };
    delete out.user_id;
    out.deleted = Boolean(row.deleted);
    for (const b of this.booleans) out[b] = Boolean(row[b]);
    return out;
  }

  toDb(value, column) {
    if (this.booleans.has(column)) return value ? 1 : 0;
    return value === undefined ? null : value;
  }

  findRow(userId, id) {
    return this.db.prepare(`SELECT * FROM ${this.table} WHERE id = ? AND user_id = ?`).get(id, userId);
  }

  list(userId, { status, q, titleId } = {}) {
    const where = ['user_id = ?', 'deleted = 0'];
    const params = [userId];
    if (status && this.columns.includes('status')) {
      where.push('status = ?');
      params.push(status);
    }
    if (q && this.columns.includes('name')) {
      where.push('name LIKE ?');
      params.push(`%${q}%`);
    }
    if (titleId && this.columns.includes('title_id')) {
      where.push('title_id = ?');
      params.push(titleId);
    }
    const sql = `SELECT * FROM ${this.table} WHERE ${where.join(' AND ')} ORDER BY updated_at DESC`;
    return this.db.prepare(sql).all(...params).map((r) => this.toJson(r));
  }

  get(userId, id) {
    const row = this.findRow(userId, id);
    if (!row || row.deleted) throw notFound(`${this.table.slice(0, -1)} ${id} not found`);
    return this.toJson(row);
  }

  /**
   * Creates a record with a client-generated UUID. Creating an id that
   * already exists for the same user is treated as an idempotent retry
   * (common when a request succeeded but the response was lost offline).
   */
  create(userId, input) {
    const data = { ...this.defaults, ...input };
    const existing = this.findRow(userId, data.id);
    if (existing) return { record: this.toJson(existing), created: false };
    if (this.db.prepare(`SELECT 1 FROM ${this.table} WHERE id = ?`).get(data.id)) {
      throw conflict('This id is already used by another account');
    }
    const problem = this.crossCheck(data);
    if (problem) throw badRequest('Validation failed', problem);

    const ts = this.now();
    const cols = ['id', 'user_id', ...this.columns, 'version', 'created_at', 'updated_at', 'deleted'];
    const values = [data.id, userId, ...this.columns.map((c) => this.toDb(data[c], c)), 1, ts, ts, 0];
    this.db
      .prepare(`INSERT INTO ${this.table} (${cols.join(',')}) VALUES (${cols.map(() => '?').join(',')})`)
      .run(...values);
    return { record: this.get(userId, data.id), created: true };
  }

  /**
   * Updates a record. If `baseVersion` is supplied and does not match the
   * stored version, another device changed it first => 409 Conflict with the
   * server copy so the client can resolve it. `force` overwrites regardless
   * (used by the client's last-writer-wins resolution).
   */
  update(userId, id, data, { baseVersion, force = false } = {}) {
    const row = this.findRow(userId, id);
    if (!row || row.deleted) throw notFound(`${this.table.slice(0, -1)} ${id} not found`);
    if (!force && baseVersion !== undefined && baseVersion !== row.version) {
      throw conflict('Record was changed on another device', { server: this.toJson(row) });
    }
    const merged = { ...row, ...data };
    for (const b of this.booleans) merged[b] = Boolean(merged[b]);
    const problem = this.crossCheck(merged);
    if (problem) throw badRequest('Validation failed', problem);

    const sets = this.columns.filter((c) => c in data);
    const ts = this.now();
    const sql = `UPDATE ${this.table} SET ${[...sets.map((c) => `${c} = ?`), 'version = version + 1', 'updated_at = ?'].join(', ')}
                 WHERE id = ? AND user_id = ?`;
    this.db.prepare(sql).run(...sets.map((c) => this.toDb(data[c], c)), ts, id, userId);
    return this.get(userId, id);
  }

  /** Soft delete so the deletion propagates to other devices on their next sync. */
  remove(userId, id) {
    const row = this.findRow(userId, id);
    if (!row) throw notFound(`${this.table.slice(0, -1)} ${id} not found`);
    if (row.deleted) return; // idempotent
    this.db
      .prepare(`UPDATE ${this.table} SET deleted = 1, version = version + 1, updated_at = ? WHERE id = ? AND user_id = ?`)
      .run(this.now(), id, userId);
  }

  /** Every row (including soft-deleted) changed after `since` – used by delta sync. */
  changesSince(userId, since) {
    const rows = since
      ? this.db.prepare(`SELECT * FROM ${this.table} WHERE user_id = ? AND updated_at > ? ORDER BY updated_at`).all(userId, since)
      : this.db.prepare(`SELECT * FROM ${this.table} WHERE user_id = ? AND deleted = 0 ORDER BY updated_at`).all(userId);
    return rows.map((r) => this.toJson(r));
  }
}

module.exports = { ResourceRepository };
