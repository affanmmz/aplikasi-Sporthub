import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import pool from '../config/db.js';
import { getJwtSecret } from '../config/jwt.js';
import { revokeToken } from '../config/tokenBlacklist.js';
import { saveResetCode, verifyResetCode, clearResetCode } from '../config/passwordResetStore.js';

const JWT_EXPIRES_IN = process.env.JWT_EXPIRES_IN || '7d';
const DEFAULT_FAVORITE_SPORTS = process.env.DEFAULT_FAVORITE_SPORTS
  ? process.env.DEFAULT_FAVORITE_SPORTS.split(',').map((s) => s.trim())
  : ['Futsal', 'Badminton'];
const DEFAULT_SKILL_LEVEL = process.env.DEFAULT_SKILL_LEVEL || 'Menengah';

export const register = async (req, res) => {
  try {
    const { fullname, email, phone, password, favoriteSports, skillLevel } = req.body;

    if (!fullname || !email || !password) {
      return res.status(400).json({ message: 'Nama lengkap, email, dan password wajib diisi' });
    }

    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    if (!emailRegex.test(email)) {
      return res.status(400).json({ message: 'Format email tidak valid' });
    }

    if (typeof password !== 'string' || password.length < 8) {
      return res.status(400).json({ message: 'Password minimal 8 karakter' });
    }

    const existingUser = await pool.query('SELECT id FROM users WHERE email = $1', [email.toLowerCase()]);
    if (existingUser.rows.length > 0) {
      return res.status(409).json({ message: 'Email sudah terdaftar, silakan login' });
    }

    const id = `usr-${Date.now()}`;
    const passwordHash = await bcrypt.hash(password, 10);
    const sports = Array.isArray(favoriteSports) && favoriteSports.length > 0
      ? favoriteSports
      : DEFAULT_FAVORITE_SPORTS;
    const level = skillLevel || DEFAULT_SKILL_LEVEL;
    const userRole = 'player';

    await pool.query(
      `INSERT INTO users (id, fullname, email, phone, password_hash, favorite_sports, skill_level, role)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8)`,
      [id, fullname, email.toLowerCase(), phone || null, passwordHash, sports, level, userRole]
    );

    const token = jwt.sign({ id, email: email.toLowerCase(), role: userRole }, getJwtSecret(), { expiresIn: JWT_EXPIRES_IN });

    res.status(201).json({
      message: 'Registrasi berhasil',
      token,
      user: {
        id,
        fullname,
        email: email.toLowerCase(),
        phone: phone || '',
        favoriteSports: sports,
        skillLevel: level,
        role: userRole,
      },
    });
  } catch (err) {
    console.error('REGISTER ERROR:', err);
    res.status(500).json({ message: err.message });
  }
};

export const login = async (req, res) => {
  try {
    const { email, password } = req.body;
    if (!email || !password) {
      return res.status(400).json({ message: 'Email dan password wajib diisi' });
    }

    const result = await pool.query('SELECT * FROM users WHERE email = $1', [email.toLowerCase()]);
    if (result.rows.length === 0) {
      return res.status(401).json({ message: 'Email atau password salah' });
    }

    const user = result.rows[0];
    const isMatch = await bcrypt.compare(password, user.password_hash || '');
    if (!isMatch) {
      return res.status(401).json({ message: 'Email atau password salah' });
    }

    const userRole = user.role || 'player';
    const token = jwt.sign({ id: user.id, email: user.email, role: userRole }, getJwtSecret(), { expiresIn: JWT_EXPIRES_IN });

    res.json({
      message: 'Login berhasil',
      token,
      user: {
        id: user.id,
        fullname: user.fullname,
        email: user.email,
        phone: user.phone || '',
        favoriteSports: user.favorite_sports || DEFAULT_FAVORITE_SPORTS,
        skillLevel: user.skill_level || DEFAULT_SKILL_LEVEL,
        role: userRole,
      },
    });
  } catch (err) {
    console.error('LOGIN ERROR:', err);
    res.status(500).json({ message: err.message });
  }
};

export const logout = (req, res) => {
  const authHeader = req.headers.authorization;
  if (authHeader && authHeader.startsWith('Bearer ')) {
    const token = authHeader.split(' ')[1];
    revokeToken(token, req.user?.exp);
  }
  res.json({ message: 'Logout berhasil' });
};

export const forgotPassword = async (req, res) => {
  try {
    const { email } = req.body;
    if (!email) {
      return res.status(400).json({ message: 'Email wajib diisi' });
    }

    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    if (!emailRegex.test(email)) {
      return res.status(400).json({ message: 'Format email tidak valid' });
    }

    const normalizedEmail = email.toLowerCase();
    const result = await pool.query('SELECT id FROM users WHERE email = $1', [normalizedEmail]);

    if (result.rows.length > 0) {
      const code = Math.floor(100000 + Math.random() * 900000).toString();
      saveResetCode(normalizedEmail, code);

      const responsePayload = {
        message: 'Jika email terdaftar, kode reset password telah dibuat',
      };
      if (process.env.NODE_ENV !== 'production') {
        responsePayload.devResetCode = code;
      }
      return res.json(responsePayload);
    }

    return res.json({
      message: 'Jika email terdaftar, kode reset password telah dibuat',
    });
  } catch (err) {
    console.error('FORGOT PASSWORD ERROR:', err);
    res.status(500).json({ message: err.message });
  }
};

export const resetPassword = async (req, res) => {
  try {
    const { email, code, newPassword } = req.body;
    if (!email || !code || !newPassword) {
      return res.status(400).json({ message: 'Email, kode reset, dan password baru wajib diisi' });
    }

    if (typeof newPassword !== 'string' || newPassword.length < 8) {
      return res.status(400).json({ message: 'Password baru minimal 8 karakter' });
    }

    const normalizedEmail = email.toLowerCase();
    if (!verifyResetCode(normalizedEmail, String(code))) {
      return res.status(400).json({ message: 'Kode reset tidak valid atau sudah kedaluwarsa' });
    }

    const passwordHash = await bcrypt.hash(newPassword, 10);
    await pool.query('UPDATE users SET password_hash = $1 WHERE email = $2', [
      passwordHash,
      normalizedEmail,
    ]);
    clearResetCode(normalizedEmail);

    res.json({ message: 'Password berhasil direset, silakan login kembali' });
  } catch (err) {
    console.error('RESET PASSWORD ERROR:', err);
    res.status(500).json({ message: err.message });
  }
};

export const getMe = async (req, res) => {
  try {
    const result = await pool.query('SELECT * FROM users WHERE id = $1', [req.user.id]);
    if (result.rows.length === 0) {
      return res.status(404).json({ message: 'Pengguna tidak ditemukan' });
    }

    const user = result.rows[0];
    res.json({
      user: {
        id: user.id,
        fullname: user.fullname,
        email: user.email,
        phone: user.phone || '',
        favoriteSports: user.favorite_sports || DEFAULT_FAVORITE_SPORTS,
        skillLevel: user.skill_level || DEFAULT_SKILL_LEVEL,
        role: user.role || 'player',
      },
    });
  } catch (err) {
    res.status(401).json({ message: 'Sesi tidak valid atau kadaluarsa', error: err.message });
  }
};

export const updatePreferences = async (req, res) => {
  try {
    const { userId, favoriteSports, skillLevel } = req.body;
    if (!userId) {
      return res.status(400).json({ message: 'userId wajib disertakan' });
    }

    const result = await pool.query(
      `UPDATE users
       SET favorite_sports = $1, skill_level = $2
       WHERE id = $3
       RETURNING *`,
      [favoriteSports || ['Futsal'], skillLevel || 'Menengah', userId]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({ message: 'User tidak ditemukan' });
    }

    const user = result.rows[0];
    res.json({
      message: 'Preferensi berhasil diperbarui',
      user: {
        id: user.id,
        fullname: user.fullname,
        email: user.email,
        phone: user.phone || '',
        favoriteSports: user.favorite_sports,
        skillLevel: user.skill_level,
        role: user.role || 'player',
      },
    });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};