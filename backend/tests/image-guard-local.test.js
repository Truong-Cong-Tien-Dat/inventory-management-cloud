import { describe, expect, it } from 'vitest';
import { createImageMutationGuard } from '../src/middleware/image-guard.js';

function check(ip, isProduction = false) {
  const guard = createImageMutationGuard({
    enabled: true,
    adminKey: '',
    isProduction,
    rateLimitPerMinute: 10,
  });
  let outcome;
  guard({ ip, get: () => undefined }, {}, (error) => { outcome = error ?? 'allowed'; });
  return outcome;
}

describe('keyless local image demo guard', () => {
  it('allows loopback only outside production', () => {
    expect(check('127.0.0.1')).toBe('allowed');
    expect(check('::1')).toBe('allowed');
    expect(check('::ffff:127.0.0.1')).toBe('allowed');
    expect(check('192.168.1.2').code).toBe('IMAGE_UNAUTHORIZED');
    expect(check('127.0.0.1', true).code).toBe('IMAGE_UNAUTHORIZED');
  });
});
