import { nanoid } from 'nanoid';
import pool from '../config/db.js';

export const getCommunities = async (req, res) => {
  try {
    const result = await pool.query('SELECT * FROM communities ORDER BY created_at DESC');
    res.json({ data: result.rows });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};

export const createCommunity = async (req, res) => {
  try {
    const { name, sport, schedule, lat, lng } = req.body;
    const id = nanoid(16);

    const inserted = await pool.query(
      `INSERT INTO communities (id, name, sport, schedule, members, lat, lng)
       VALUES ($1, $2, $3, $4, 1, $5, $6)
       RETURNING *`,
      [id, name, sport, schedule, lat, lng]
    );

    res.status(201).json({ data: inserted.rows[0] });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};

export const getChallenges = async (req, res) => {
  try {
    const result = await pool.query('SELECT * FROM challenges ORDER BY created_at DESC');
    const formatted = result.rows.map((c) => ({
      id: c.id,
      isOpponent: c.is_opponent,
      schedule: c.schedule,
      title: c.title,
      sport: c.sport,
      venue: c.venue,
      level: c.level,
      note: c.note,
    }));

    res.json({ data: formatted });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};

export const createChallenge = async (req, res) => {
  try {
    const { userId, isOpponent, schedule, title, sport, venue, level, note } = req.body;
    const id = nanoid(16);

    const inserted = await pool.query(
      `INSERT INTO challenges (id, user_id, is_opponent, schedule, title, sport, venue, level, note)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
       RETURNING *`,
      [id, userId || null, isOpponent, schedule, title, sport, venue, level, note || '']
    );

    const row = inserted.rows[0];
    res.status(201).json({
      data: {
        id: row.id,
        isOpponent: row.is_opponent,
        schedule: row.schedule,
        title: row.title,
        sport: row.sport,
        venue: row.venue,
        level: row.level,
        note: row.note,
      },
    });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};