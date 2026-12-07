/**
 * middleware/revalidate.middleware.js
 * App-level conditional GETs that cannot leak between users.
 *
 * Standard ETags are off on purpose (see server.js): browsers reused one
 * user's cached response for the next user. This is opt-in and private to
 * the EDMS app instead:
 *   - only for GET requests carrying `X-EDMS-If-None-Match` (the app sends
 *     it with the tag it saved, in its own per-user cache);
 *   - the tag hashes the user id + company id + body, so it can never match
 *     another user's data;
 *   - responses stay `Cache-Control: no-store`, so the browser itself never
 *     stores them.
 * A match answers 304 with no body — the app reuses its saved copy and
 * skips downloading/parsing large lists again.
 */
const crypto = require('crypto');

function revalidate(req, res, next) {
  if (req.method !== 'GET') return next();
  const original = res.json.bind(res);
  res.json = (body) => {
    if (res.statusCode !== 200 || !req.user) return original(body);
    const text = JSON.stringify(body);
    const tag = `"${crypto.createHash('sha1').update(`${req.user.id}:${req.user.companyId}:`).update(text).digest('base64url')}"`;
    res.set('X-EDMS-ETag', tag);
    if (req.get('X-EDMS-If-None-Match') === tag) return res.status(304).end();
    res.set('Content-Type', 'application/json; charset=utf-8');
    return res.send(text);
  };
  return next();
}

module.exports = { revalidate };
