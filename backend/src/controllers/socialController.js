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

export const joinCommunity = async (req, res) => {
  try {
    const { id } = req.params;
    const { userName } = req.body;
    const userId = req.user.id;

    if (userId) {
      const check = await pool.query(
        'SELECT 1 FROM community_members WHERE community_id = $1 AND user_id = $2',
        [id, userId]
      );
      if (check.rows.length === 0) {
        await pool.query(
          'INSERT INTO community_members (community_id, user_id) VALUES ($1, $2)',
          [id, userId]
        );
        await pool.query(
          'UPDATE communities SET members = members + 1 WHERE id = $1',
          [id]
        );
        await pool.query(
          `INSERT INTO community_messages (id, community_id, user_id, sender_name, message)
           VALUES ($1, $2, $3, $4, $5)`,
          [nanoid(16), id, userId, 'Sistem', `${userName || 'Pemain'} bergabung ke grup!`]
        );
      }
    }

    const updated = await pool.query('SELECT * FROM communities WHERE id = $1', [id]);
    res.json({ data: updated.rows[0] });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};

export const getCommunityMessages = async (req, res) => {
  try {
    const { id } = req.params;
    const result = await pool.query(
      'SELECT * FROM community_messages WHERE community_id = $1 ORDER BY created_at ASC',
      [id]
    );
    res.json({ data: result.rows });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};

export const sendCommunityMessage = async (req, res) => {
  try {
    const { id } = req.params;
    const { senderName, message } = req.body;
    const userId = req.user.id;

    const inserted = await pool.query(
      `INSERT INTO community_messages (id, community_id, user_id, sender_name, message)
       VALUES ($1, $2, $3, $4, $5)
       RETURNING *`,
      [nanoid(16), id, userId || null, senderName || 'Pemain', message]
    );

    res.status(201).json({ data: inserted.rows[0] });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};

const formatChallenge = (c) => {
  const participants = Array.isArray(c.participants) ? c.participants : [];
  return {
    id: c.id,
    userId: c.user_id,
    isOpponent: c.is_opponent,
    schedule: c.schedule,
    title: c.title,
    sport: c.sport,
    venue: c.venue,
    level: c.level,
    note: c.note,
    status: c.status || 'open',
    acceptedBy: c.accepted_by,
    acceptedById: c.accepted_by_id,
    maxPlayers: Number(c.max_players) || (c.is_opponent ? 2 : 4),
    participants,
  };
};

export const getChallenges = async (req, res) => {
  try {
    const result = await pool.query('SELECT * FROM challenges ORDER BY created_at DESC');
    res.json({ data: result.rows.map(formatChallenge) });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};

export const createChallenge = async (req, res) => {
  try {
    const {
      userId,
      creatorName,
      isOpponent,
      schedule,
      title,
      sport,
      venue,
      level,
      note,
      maxPlayers,
    } = req.body;
    const id = nanoid(16);
    const quota = isOpponent ? 2 : Math.max(2, Number(maxPlayers) || 4);
    const initialParticipants =
      !isOpponent && userId
        ? [{ id: userId, name: creatorName || 'Host' }]
        : [];

    const inserted = await pool.query(
      `INSERT INTO challenges (id, user_id, is_opponent, schedule, title, sport, venue, level, note, status, max_players, participants)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, 'open', $10, $11::jsonb)
       RETURNING *`,
      [
        id,
        userId || null,
        isOpponent,
        schedule,
        title,
        sport,
        venue,
        level,
        note || '',
        quota,
        JSON.stringify(initialParticipants),
      ]
    );

    res.status(201).json({ data: formatChallenge(inserted.rows[0]) });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};

export const acceptChallenge = async (req, res) => {
  try {
    const { id } = req.params;
    const { challengerId, challengerName } = req.body;

    const existing = await pool.query('SELECT * FROM challenges WHERE id = $1', [id]);
    if (existing.rows.length === 0) {
      return res.status(404).json({ message: 'Tantangan tidak ditemukan' });
    }

    const current = existing.rows[0];
    if (challengerId && current.user_id && challengerId === current.user_id) {
      return res.status(400).json({
        message: 'Kamu adalah pembuat postingan ini',
      });
    }

    // Mode 1: Cari Lawan (Eksklusif 1 vs 1)
    if (current.is_opponent) {
      if (current.status === 'matched') {
        return res.status(409).json({
          message: `Tantangan ini sudah ada lawannya (${current.accepted_by})`,
        });
      }

      const updated = await pool.query(
        `UPDATE challenges
         SET status = 'matched', accepted_by = $1, accepted_by_id = $2
         WHERE id = $3 AND (status IS NULL OR status = 'open')
         RETURNING *`,
        [challengerName || 'Tim Penantang', challengerId || null, id]
      );

      if (updated.rows.length === 0) {
        return res.status(409).json({ message: 'Tantangan ini sudah diambil lawan lain' });
      }

      await pool.query(
        `INSERT INTO challenge_messages (id, challenge_id, user_id, sender_name, message)
         VALUES ($1, $2, $3, $4, $5)`,
        [
          nanoid(16),
          id,
          challengerId || null,
          'Sistem',
          `${challengerName || 'Lawan'} menerima tantangan ini! Silakan koordinasi jadwal & lapangan di sini.`,
        ]
      );

      return res.json({ data: formatChallenge(updated.rows[0]) });
    }

    // Mode 2: Cari Rekan (Open Play / Mabar Multi-Pemain)
    const participants = Array.isArray(current.participants) ? [...current.participants] : [];
    const maxPlayers = Number(current.max_players) || 4;

    if (challengerId && participants.some((p) => p.id === challengerId)) {
      return res.status(409).json({ message: 'Kamu sudah tergabung dalam sesi mabar ini' });
    }
    if (participants.length >= maxPlayers || current.status === 'matched') {
      return res.status(409).json({ message: 'Kuota pemain mabar ini sudah penuh' });
    }

    participants.push({
      id: challengerId || nanoid(8),
      name: challengerName || 'Pemain',
    });
    const newStatus = participants.length >= maxPlayers ? 'matched' : 'open';

    const updated = await pool.query(
      `UPDATE challenges
       SET participants = $1::jsonb, status = $2, accepted_by = $3
       WHERE id = $4
       RETURNING *`,
      [
        JSON.stringify(participants),
        newStatus,
        participants.map((p) => p.name).join(', '),
        id,
      ]
    );

    await pool.query(
      `INSERT INTO challenge_messages (id, challenge_id, user_id, sender_name, message)
       VALUES ($1, $2, $3, $4, $5)`,
      [
        nanoid(16),
        id,
        challengerId || null,
        'Sistem',
        `${challengerName || 'Pemain'} bergabung ke sesi mabar (${participants.length}/${maxPlayers})!`,
      ]
    );

    res.json({ data: formatChallenge(updated.rows[0]) });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};

export const deleteChallenge = async (req, res) => {
  try {
    const { id } = req.params;
    const { userId } = req.body;

    const existing = await pool.query('SELECT * FROM challenges WHERE id = $1', [id]);
    if (existing.rows.length === 0) {
      return res.status(404).json({ message: 'Postingan tidak ditemukan' });
    }

    const current = existing.rows[0];
    if (userId && current.user_id && current.user_id !== userId) {
      return res.status(403).json({ message: 'Hanya pembuat yang dapat membatalkan postingan ini' });
    }
    if (current.is_opponent && current.status === 'matched') {
      return res.status(400).json({ message: 'Tantangan yang sudah memiliki lawan tidak bisa dibatalkan' });
    }

    await pool.query('DELETE FROM challenge_messages WHERE challenge_id = $1', [id]);
    await pool.query('DELETE FROM challenges WHERE id = $1', [id]);
    res.json({ success: true, id });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};

const isChallengeParticipant = (challenge, userId) => {
  if (!userId) return false;
  if (challenge.is_opponent) {
    if (challenge.status !== 'matched') return false;
    return challenge.user_id === userId || challenge.accepted_by_id === userId;
  }
  const participants = Array.isArray(challenge.participants) ? challenge.participants : [];
  return (
    challenge.user_id === userId ||
    participants.some((p) => p.id === userId)
  );
};

export const getChallengeMessages = async (req, res) => {
  try {
    const { id } = req.params;
    const { userId } = req.query;

    const chRes = await pool.query('SELECT * FROM challenges WHERE id = $1', [id]);
    if (chRes.rows.length === 0) {
      return res.status(404).json({ message: 'Tantangan tidak ditemukan' });
    }

    if (!isChallengeParticipant(chRes.rows[0], userId)) {
      return res.status(403).json({
        message: 'Akses ditolak. Hanya peserta yang tergabung yang dapat melihat chat ini.',
      });
    }

    const result = await pool.query(
      'SELECT * FROM challenge_messages WHERE challenge_id = $1 ORDER BY created_at ASC',
      [id]
    );
    res.json({ data: result.rows });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};

export const sendChallengeMessage = async (req, res) => {
  try {
    const { id } = req.params;
    const { senderName, message } = req.body;
    const userId = req.user.id;

    if (!message || !message.trim()) {
      return res.status(400).json({ message: 'Pesan tidak boleh kosong' });
    }

    const chRes = await pool.query('SELECT * FROM challenges WHERE id = $1', [id]);
    if (chRes.rows.length === 0) {
      return res.status(404).json({ message: 'Tantangan tidak ditemukan' });
    }

    if (!isChallengeParticipant(chRes.rows[0], userId)) {
      return res.status(403).json({
        message: 'Akses ditolak. Hanya peserta yang tergabung yang dapat mengirim pesan.',
      });
    }

    const inserted = await pool.query(
      `INSERT INTO challenge_messages (id, challenge_id, user_id, sender_name, message)
       VALUES ($1, $2, $3, $4, $5)
       RETURNING *`,
      [nanoid(16), id, userId || null, senderName || 'Pemain', message.trim()]
    );

    res.status(201).json({ data: inserted.rows[0] });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};