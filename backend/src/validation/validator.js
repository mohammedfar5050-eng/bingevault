'use strict';
const { badRequest } = require('../errors');

/**
 * Tiny declarative validator. A schema maps field names to rules:
 *   { type: 'string'|'int'|'bool'|'date'|'enum'|'uuid', required, min, max, values, nullable }
 * For strings min/max are lengths; for ints they are values.
 *
 * validate(schema, body, { partial }) returns a clean object containing only
 * known fields, or throws a 400 with a per-field error map.
 */
const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const DATE_RE = /^\d{4}-\d{2}-\d{2}$/;

function checkField(name, rule, value) {
  if (value === null && rule.nullable) return null;
  switch (rule.type) {
    case 'string': {
      if (typeof value !== 'string') return `${name} must be text`;
      const v = value.trim();
      if (rule.min !== undefined && v.length < rule.min) return `${name} must be at least ${rule.min} characters`;
      if (rule.max !== undefined && v.length > rule.max) return `${name} must be at most ${rule.max} characters`;
      if (rule.pattern && !rule.pattern.test(v)) return rule.patternMessage || `${name} is not valid`;
      return null;
    }
    case 'int': {
      if (!Number.isInteger(value)) return `${name} must be a whole number`;
      if (rule.min !== undefined && value < rule.min) return `${name} must be ≥ ${rule.min}`;
      if (rule.max !== undefined && value > rule.max) return `${name} must be ≤ ${rule.max}`;
      return null;
    }
    case 'bool':
      return typeof value === 'boolean' ? null : `${name} must be true or false`;
    case 'enum':
      return rule.values.includes(value) ? null : `${name} must be one of: ${rule.values.join(', ')}`;
    case 'uuid':
      return typeof value === 'string' && UUID_RE.test(value) ? null : `${name} must be a UUID`;
    case 'date': {
      if (typeof value !== 'string' || !DATE_RE.test(value)) return `${name} must be a date (YYYY-MM-DD)`;
      const d = new Date(`${value}T00:00:00Z`);
      return Number.isNaN(d.getTime()) || d.toISOString().slice(0, 10) !== value ? `${name} is not a real date` : null;
    }
    default:
      return `${name} has an unknown rule`;
  }
}

function validate(schema, body, { partial = false } = {}) {
  if (body === null || typeof body !== 'object' || Array.isArray(body)) {
    throw badRequest('Request body must be a JSON object');
  }
  const errors = {};
  const clean = {};
  for (const [name, rule] of Object.entries(schema)) {
    const present = Object.prototype.hasOwnProperty.call(body, name) && body[name] !== undefined;
    if (!present) {
      if (rule.required && !partial) errors[name] = `${name} is required`;
      continue;
    }
    const error = checkField(name, rule, body[name]);
    if (error) errors[name] = error;
    else clean[name] = typeof body[name] === 'string' ? body[name].trim() : body[name];
  }
  if (Object.keys(errors).length) throw badRequest('Validation failed', errors);
  return clean;
}

module.exports = { validate, UUID_RE };
