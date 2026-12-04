const RATE_WINDOW_MS = 60_000;
const MAX_TRACKED_IPS = 10_000;

function pruneExpiredBuckets(buckets, now) {
  if (buckets.size < MAX_TRACKED_IPS) return;
  for (const [key, bucket] of buckets) {
    if (now - bucket.start >= RATE_WINDOW_MS) {
      buckets.delete(key);
    }
  }
}

export function createIpRateLimiter(limitPerMinute) {
  const buckets = new Map();

  return function consume(ip, now = Date.now()) {
    const key = ip || 'unknown';
    pruneExpiredBuckets(buckets, now);

    let bucket = buckets.get(key);
    if (!bucket || now - bucket.start >= RATE_WINDOW_MS) {
      bucket = { start: now, count: 0 };
      buckets.set(key, bucket);
    }
    bucket.count += 1;
    return bucket.count <= limitPerMinute;
  };
}
