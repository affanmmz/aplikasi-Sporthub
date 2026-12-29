const revokedTokens = new Map();

export const revokeToken = (token, expSeconds) => {
  const expiresAt = expSeconds ? expSeconds * 1000 : Date.now() + 7 * 24 * 60 * 60 * 1000;
  revokedTokens.set(token, expiresAt);
};

export const isTokenRevoked = (token) => {
  const expiresAt = revokedTokens.get(token);
  if (!expiresAt) return false;
  if (Date.now() > expiresAt) {
    revokedTokens.delete(token);
    return false;
  }
  return true;
};
