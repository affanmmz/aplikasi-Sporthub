import test from 'node:test';
import assert from 'node:assert/strict';
import { getJwtSecret } from '../src/config/jwt.js';
import { revokeToken, isTokenRevoked } from '../src/config/tokenBlacklist.js';
import { saveResetCode, verifyResetCode, clearResetCode } from '../src/config/passwordResetStore.js';
import { createRateLimiter } from '../src/middleware/rateLimitMiddleware.js';

test('getJwtSecret throws when JWT_SECRET is not set', () => {
  const prev = process.env.JWT_SECRET;
  delete process.env.JWT_SECRET;
  assert.throws(() => getJwtSecret(), /JWT_SECRET/);
  process.env.JWT_SECRET = prev;
});

test('tokenBlacklist revokes and detects revoked tokens', () => {
  const token = 'sample.jwt.token';
  assert.equal(isTokenRevoked(token), false);
  revokeToken(token, Math.floor(Date.now() / 1000) + 60);
  assert.equal(isTokenRevoked(token), true);
});

test('passwordResetStore saves, verifies, and clears reset codes', () => {
  const email = 'Test@Example.com';
  saveResetCode(email, '123456');
  assert.equal(verifyResetCode('test@example.com', '123456'), true);
  assert.equal(verifyResetCode('test@example.com', '000000'), false);
  clearResetCode(email);
  assert.equal(verifyResetCode('test@example.com', '123456'), false);
});

test('createRateLimiter blocks requests exceeding max', () => {
  const limiter = createRateLimiter({ windowMs: 60_000, max: 2 });
  const req = { ip: '127.0.0.1' };
  let statusCode = 200;
  let nextCalls = 0;

  const res = {
    status(code) {
      statusCode = code;
      return this;
    },
    json() {
      return this;
    },
  };

  limiter(req, res, () => { nextCalls += 1; });
  limiter(req, res, () => { nextCalls += 1; });
  limiter(req, res, () => { nextCalls += 1; });

  assert.equal(nextCalls, 2);
  assert.equal(statusCode, 429);
});
