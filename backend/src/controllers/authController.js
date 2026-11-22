import { nanoid } from 'nanoid';
import jwt from 'jsonwebtoken';
import pool from '../config/db.js';

export const loginOrRegister = async (req, res) => {
  try {
    const { phone, email, fullname, favoriteSports, skillLevel } = req.body;

    if (!phone && !email) {
      return res.status(400).json({ message: 'Nomor HP atau email wajib diisi' });
    }

    const existing = await pool.query(
      'SELECT * FROM users WHERE (phone = $1 AND $1 IS NOT NULL) OR (email = $2 AND $2 IS NOT NULL) LIMIT 1',
      [phone || null, email || null]
    );

    let user = existing.rows[0];

    if (!user) {
      const id = nanoid(16);
      const created = await pool.query(
        `INSERT INTO users (id, phone, email, fullname, favorite_sports, skill_level)
         VALUES ($1, $2, $3, $4, $5, $6)
         RETURNING *`,
        [
          id,
          phone || null,
          email || null,
          fullname || 'Pemain SportHub',
          favoriteSports || ['Futsal', 'Badminton'],
          skillLevel || 'Menengah',
        ]
      );
      user = created.rows[0];
    }

    const token = jwt.sign(
      { userId: user.id, role: user.role },
      process.env.JWT_SECRET,
      { expiresIn: '30d' }
    );

    res.json({ token, user });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};

export const updatePreferences = async (req, res) => {
  try {
    const { userId, fullname, favoriteSports, skillLevel } = req.body;

    const updated = await pool.query(
      `UPDATE users
       SET fullname = COALESCE($1, fullname),
           favorite_sports = COALESCE($2, favorite_sports),
           skill_level = COALESCE($3, skill_level),
           updated_at = CURRENT_TIMESTAMP
       WHERE id = $4
       RETURNING *`,
      [fullname || null, favoriteSports || null, skillLevel || null, userId]
    );

    if (updated.rows.length === 0) {
      return res.status(404).json({ message: 'User tidak ditemukan' });
    }

    res.json({ user: updated.rows[0] });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};