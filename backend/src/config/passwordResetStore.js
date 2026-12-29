const resetTokens = new Map();

export const saveResetCode = (email, code, ttlMs = 15 * 60 * 1000) => {
  resetTokens.set(email.toLowerCase(), {
    code,
    expiresAt: Date.now() + ttlMs,
  });
};

export const verifyResetCode = (email, code) => {
  const key = email.toLowerCase();
  const entry = resetTokens.get(key);
  if (!entry) return false;
  if (Date.now() > entry.expiresAt) {
    resetTokens.delete(key);
    return false;
  }
  return entry.code === code;
};

export const clearResetCode = (email) => {
  resetTokens.delete(email.toLowerCase());
};
