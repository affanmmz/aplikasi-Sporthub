export const createRateLimiter = ({ windowMs = 15 * 60 * 1000, max = 10, message } = {}) => {
  const hits = new Map();

  return (req, res, next) => {
    const now = Date.now();
    const key = req.ip || req.socket?.remoteAddress || 'unknown';
    const entry = hits.get(key);

    if (!entry || now > entry.resetAt) {
      hits.set(key, { count: 1, resetAt: now + windowMs });
      return next();
    }

    if (entry.count >= max) {
      return res.status(429).json({
        message: message || 'Terlalu banyak percobaan, silakan coba lagi nanti',
      });
    }

    entry.count += 1;
    next();
  };
};
