export const validateBody = (rules) => {
  return (req, res, next) => {
    const errors = [];

    for (const [field, rule] of Object.entries(rules)) {
      const value = req.body?.[field];

      if (rule.required && (value === undefined || value === null || String(value).trim() === '')) {
        errors.push(`${field} wajib diisi`);
        continue;
      }

      if (value === undefined || value === null || value === '') continue;

      if (rule.type === 'string' && typeof value !== 'string') {
        errors.push(`${field} harus berupa teks`);
      } else if (rule.type === 'number') {
        const num = Number(value);
        if (Number.isNaN(num) || (rule.min !== undefined && num < rule.min)) {
          errors.push(`${field} harus berupa angka${rule.min !== undefined ? ` minimal ${rule.min}` : ''}`);
        }
      }
    }

    if (errors.length > 0) {
      return res.status(400).json({ message: errors.join(', ') });
    }
    next();
  };
};
