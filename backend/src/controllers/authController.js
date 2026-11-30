import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import pool from '../config/db.js';

const JWT_SECRET = process.env.JWT_SECRET || 'sporthub_secret_key_2026';

export const getMe = async (req, res) => {
  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return res.status(401).json({ success: false, message: 'Token tidak ditemukan' });
  }

  try {
    const token = authHeader.split(' ')[1];
    const decoded = jwt.verify(token, JWT_SECRET);
    const result = await pool.query(
      'SELECT id, fullname, email, favorite_sports, skill_level FROM users WHERE id = $1',
      [decoded.id]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({ success: false, message: 'User tidak ditemukan' });
    }

    res.json({ success: true, user: result.rows[0] });
  } catch (err) {
    res.status(401).json({ success: false, message: 'Sesi telah berakhir, silakan login ulang' });
  }
};

export const registerUser = async (req, res) => {
  const {
    fullname,
    email,
    password,
    favoriteSports = ['Futsal'],
    skillLevel = 'Menengah',
  } = req.body;

  if (!fullname || !email || !password) {
    return res
      .status(400)
      .json({ success: false, message: 'Nama lengkap, email, dan password wajib diisi' });
  }

  try {
    const existing = await pool.query('SELECT id FROM users WHERE email = $1', [
      email.toLowerCase(),
    ]);
    if (existing.rows.length > 0) {
      return res.status(409).json({ success: false, message: 'Email sudah terdaftar' });
    }

    const id = `usr-${Date.now()}`;
    const hashedPassword = await bcrypt.hash(password, 10);

    const result = await pool.query(
      `INSERT INTO users (id, fullname, email, password_hash, favorite_sports, skill_level)
       VALUES ($1, $2, $3, $4, $5, $6)
       RETURNING id, fullname, email, favorite_sports, skill_level`,
      [id, fullname, email.toLowerCase(), hashedPassword, favoriteSports, skillLevel]
    );

    const user = result.rows[0];
    const token = jwt.sign({ id: user.id, email: user.email }, JWT_SECRET, { expiresIn: '7d' });

    res.status(201).json({ success: true, token, user });
  } catch (err) {
    console.error('Register error:', err);
    res.status(500).json({ success: false, message: 'Gagal mendaftarkan akun' });
  }
};

export const loginUser = async (req, res) => {
  const { email, password } = req.body;

  if (!email || !password) {
    return res.status(400).json({ success: false, message: 'Email dan password wajib diisi' });
  }

  try {
    const result = await pool.query('SELECT * FROM users WHERE email = $1', [
      email.toLowerCase(),
    ]);
    if (result.rows.length === 0) {
      return res.status(401).json({ success: false, message: 'Email atau password salah' });
    }

    const user = result.rows[0];
    if (!user.password_hash) {
      return res
        .status(401)
        .json({ success: false, message: 'Akun lama belum memiliki password, silakan daftar baru' });
    }

    const isMatch = await bcrypt.compare(password, user.password_hash);
    if (!isMatch) {
      return res.status(401).json({ success: false, message: 'Email atau password salah' });
    }

    const token = jwt.sign({ id: user.id, email: user.email }, JWT_SECRET, { expiresIn: '7d' });

    res.json({
      success: true,
      token,
      user: {
        id: user.id,
        fullname: user.fullname,
        email: user.email,
        favorite_sports: user.favorite_sports,
        skill_level: user.skill_level,
      },
    });
  } catch (err) {
    console.error('Login error:', err);
    res.status(500).json({ success: false, message: 'Terjadi kesalahan saat login' });
  }
};

export const loginOrRegister = async (req, res) => {
  if (req.body.password) {
    return loginUser(req, res);
  }

  const {
    phone,
    email,
    fullname = 'Atlet SportHub',
    favoriteSports = ['Futsal', 'Badminton'],
    skillLevel = 'Menengah',
  } = req.body;

  try {
    const identifier = email ? email.toLowerCase() : phone;
    const field = email ? 'email' : 'phone';

    let result = await pool.query(`SELECT * FROM users WHERE ${field} = $1`, [identifier]);
    let user = result.rows[0];

    if (!user) {
      const id = `usr-${Date.now()}`;
      const inserted = await pool.query(
        `INSERT INTO users (id, fullname, email, phone, favorite_sports, skill_level)
         VALUES ($1, $2, $3, $4, $5, $6)
         RETURNING *`,
        [id, fullname, email ? email.toLowerCase() : null, phone || null, favoriteSports, skillLevel]
      );
      user = inserted.rows[0];
    }

    const token = jwt.sign({ id: user.id, email: user.email }, JWT_SECRET, { expiresIn: '7d' });
    res.json({ success: true, token, user });
  } catch (err) {
    console.error('loginOrRegister error:', err);
    res.status(500).json({ success: false, message: 'Gagal memproses login' });
  }
};

export const updatePreferences = async (req, res) => {
  const { userId, favoriteSports, skillLevel } = req.body;

  try {
    const result = await pool.query(
      `UPDATE users
       SET favorite_sports = COALESCE($1, favorite_sports),
           skill_level = COALESCE($2, skill_level)
       WHERE id = $3
       RETURNING id, fullname, email, favorite_sports, skill_level`,
      [favoriteSports, skillLevel, userId]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({ success: false, message: 'User tidak ditemukan' });
    }

    res.json({ success: true, user: result.rows[0] });
  } catch (err) {
    console.error('updatePreferences error:', err);
    res.status(500).json({ success: false, message: 'Gagal memperbarui preferensi' });
  }
};