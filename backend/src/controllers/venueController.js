import { nanoid } from 'nanoid';
import pool from '../config/db.js';

const DEFAULT_COURT_NAME = process.env.DEFAULT_COURT_NAME || 'Lapangan Utama';

export const getVenues = async (req, res) => {
  try {
    const result = await pool.query('SELECT * FROM venues ORDER BY id DESC');
    res.json({ data: result.rows, venues: result.rows });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};

export const getBookings = async (req, res) => {
  try {
    const { venueName, dateText } = req.query;
    const conditions = [];
    const params = [];

    const effectiveUserId = req.user.role === 'venue_admin' ? req.query.userId : req.user.id;
    if (effectiveUserId) {
      params.push(effectiveUserId);
      conditions.push(`user_id = $${params.length}`);
    }
    if (venueName) {
      params.push(venueName.toUpperCase());
      conditions.push(`UPPER(venue_name) = $${params.length}`);
      conditions.push(`status != 'cancelled'`);
    }
    if (dateText) {
      params.push(dateText);
      conditions.push(`date_text = $${params.length}`);
    }

    const whereClause =
      conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';
    const query = `SELECT * FROM bookings ${whereClause} ORDER BY created_at DESC`;

    const result = await pool.query(query, params);
    res.json({ data: result.rows, bookings: result.rows });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};

export const createBooking = async (req, res) => {
  const client = await pool.connect();
  try {
    const {
      venueId,
      venueName,
      courtName,
      dateText,
      timeSlot,
      equipments,
      totalPaid,
    } = req.body;
    const userId = req.user.id;

    if (!venueName || !dateText || !timeSlot) {
      return res.status(400).json({ message: 'Data pemesanan tidak lengkap' });
    }

    await client.query('BEGIN');

    const conflict = await client.query(
      `SELECT id FROM bookings
       WHERE UPPER(venue_name) = UPPER($1) AND date_text = $2 AND time_slot = $3 AND status != 'cancelled'
       FOR UPDATE`,
      [venueName, dateText, timeSlot]
    );

    if (conflict.rows.length > 0) {
      await client.query('ROLLBACK');
      return res.status(409).json({
        message: 'Slot jam pada tanggal tersebut sudah dipesan pemain lain',
      });
    }

    const id = `bk-${nanoid(10)}`;
    const bookingCode = `SH-${Math.floor(1000 + Math.random() * 9000)}`;

    const inserted = await client.query(
      `INSERT INTO bookings (
        id, user_id, venue_id, venue_name, court_name, date_text, time_slot,
        equipments, total_paid, status, booking_code
      )
      VALUES ($1, $2, $3, $4, $5, $6, $7, $8::jsonb, $9, 'booked', $10)
      RETURNING *`,
      [
        id,
        userId || null,
        venueId || null,
        venueName,
        courtName || DEFAULT_COURT_NAME,
        dateText,
        timeSlot,
        JSON.stringify(equipments || []),
        Number(totalPaid) || 0,
        bookingCode,
      ]
    );

    await client.query('COMMIT');

    res.status(201).json({
      message: 'Booking berhasil',
      data: inserted.rows[0],
      booking: inserted.rows[0],
    });
  } catch (err) {
    await client.query('ROLLBACK').catch(() => {});
    res.status(500).json({ message: err.message });
  } finally {
    client.release();
  }
};

export const checkInBooking = async (req, res) => {
  try {
    const { id } = req.params;
    const updated = await pool.query(
      `UPDATE bookings SET status = 'checked_in'
       WHERE id = $1 AND status = 'booked'
       RETURNING *`,
      [id]
    );

    if (updated.rows.length === 0) {
      return res.status(400).json({ message: 'Tiket tidak valid atau sudah dipakai' });
    }

    res.json({ message: 'Check-In berhasil', data: updated.rows[0] });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};

export const cancelBooking = async (req, res) => {
  try {
    const { id } = req.params;
    const updated = await pool.query(
      `UPDATE bookings SET status = 'cancelled'
       WHERE id = $1 AND status = 'booked'
       RETURNING *`,
      [id]
    );

    if (updated.rows.length === 0) {
      return res.status(400).json({ message: 'Booking tidak dapat dibatalkan' });
    }

    res.json({ message: 'Booking dibatalkan', data: updated.rows[0] });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};

export const createVenue = async (req, res) => {
  try {
    const { ownerId, name, sport, city, address, price, lat, lng, courtName, equipments } = req.body;

    if (!name || !sport || !city) {
      return res.status(400).json({ message: 'Nama venue, cabang olahraga, dan kota wajib diisi' });
    }

    const id = `vn-${nanoid(10)}`;
    const inserted = await pool.query(
      `INSERT INTO venues (
        id, owner_id, name, sport, city, address, price, lat, lng, court_name, equipments, booked_slots
      )
      VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11::jsonb, '{}'::text[])
      RETURNING *`,
      [
        id,
        ownerId || null,
        name,
        sport,
        city,
        address || '-',
        Number(price) || 100000,
        Number(lat) || -7.3298,
        Number(lng) || 112.7312,
        courtName || DEFAULT_COURT_NAME,
        JSON.stringify(equipments || []),
      ]
    );

    res.status(201).json({
      message: 'Venue berhasil ditambahkan',
      data: inserted.rows[0],
      venue: inserted.rows[0],
    });
  } catch (err) {
    console.error('CREATE VENUE ERROR:', err);
    res.status(500).json({ message: err.message });
  }
};

export const getAdminVenueBookings = async (req, res) => {
  try {
    const { ownerId, period = 'Weekly' } = req.query;
    const venuesRes = ownerId
      ? await pool.query('SELECT * FROM venues WHERE owner_id = $1 ORDER BY id DESC', [ownerId])
      : await pool.query('SELECT * FROM venues WHERE owner_id IS NOT NULL ORDER BY id DESC');

    const myVenues = venuesRes.rows;
    const venueNamesUpper = myVenues.map((v) => v.name.toUpperCase());
    const venueIds = myVenues.map((v) => v.id);

    if (venueNamesUpper.length === 0) {
      return res.json({
        venues: [],
        bookings: [],
        totalRevenue: 0,
        weeklySeries: [0, 0, 0, 0, 0, 0, 0],
        dailyBars: [
          { label: 'Sen', booked: 0, checkedIn: 0 },
          { label: 'Sel', booked: 0, checkedIn: 0 },
          { label: 'Rab', booked: 0, checkedIn: 0 },
          { label: 'Kam', booked: 0, checkedIn: 0 },
          { label: 'Jum', booked: 0, checkedIn: 0 },
          { label: 'Sab', booked: 0, checkedIn: 0 },
          { label: 'Min', booked: 0, checkedIn: 0 },
        ],
      });
    }

    let dateFilter = '';
    if (period === 'Today') {
      dateFilter = `AND DATE(COALESCE(created_at, NOW())) = CURRENT_DATE`;
    } else if (period === 'Weekly') {
      dateFilter = `AND COALESCE(created_at, NOW()) >= NOW() - INTERVAL '7 days'`;
    } else if (period === 'Monthly') {
      dateFilter = `AND COALESCE(created_at, NOW()) >= NOW() - INTERVAL '30 days'`;
    }

    const bookingsRes = await pool.query(
      `SELECT * FROM bookings
       WHERE (UPPER(venue_name) = ANY($1) OR venue_id = ANY($2)) ${dateFilter}
       ORDER BY created_at DESC NULLS LAST`,
      [venueNamesUpper, venueIds]
    );

    const bookings = bookingsRes.rows;
    const validBookings = bookings.filter((b) => b.status !== 'cancelled');
    const totalRevenue = validBookings.reduce((sum, b) => sum + Number(b.total_paid || 0), 0);

    const revByDay = [0, 0, 0, 0, 0, 0, 0];
    const dayLabels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    const barStats = dayLabels.map((label) => ({ label, booked: 0, checkedIn: 0 }));

    validBookings.forEach((b) => {
      const dt = b.created_at ? new Date(b.created_at) : new Date();
      const dow = dt.getDay();
      revByDay[dow] += Number(b.total_paid || 0);

      const barIdx = dow === 0 ? 6 : dow - 1;
      barStats[barIdx].booked += 1;
      if (b.status === 'checked_in') {
        barStats[barIdx].checkedIn += 1;
      }
    });

    const maxRev = Math.max(...revByDay, 1);
    const weeklySeries = revByDay.map((v) => v / maxRev);

    res.json({
      venues: myVenues,
      bookings,
      totalRevenue,
      weeklySeries,
      dailyBars: barStats,
    });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};

export const verifyTicketByCode = async (req, res) => {
  try {
    const { bookingCode } = req.body;
    if (!bookingCode) {
      return res.status(400).json({ message: 'Kode booking wajib diisi' });
    }

    const updated = await pool.query(
      `UPDATE bookings SET status = 'checked_in'
       WHERE UPPER(booking_code) = UPPER($1) AND status = 'booked'
       RETURNING *`,
      [bookingCode.trim()]
    );

    if (updated.rows.length === 0) {
      return res.status(400).json({
        message: 'Kode tiket tidak valid, dibatalkan, atau sudah dipakai',
      });
    }

    res.json({
      message: 'Check-In Berhasil! Pemain terverifikasi.',
      data: updated.rows[0],
      booking: updated.rows[0],
    });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};