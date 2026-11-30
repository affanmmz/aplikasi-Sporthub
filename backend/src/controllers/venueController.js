import pool from '../config/db.js';

export const getVenues = async (req, res) => {
  try {
    const result = await pool.query('SELECT * FROM venues ORDER BY name ASC');
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('getVenues error:', err);
    res.status(500).json({ success: false, message: 'Gagal mengambil data venue' });
  }
};

const formatBooking = (row) => ({
  id: row.id,
  userId: row.user_id,
  bookingCode: row.booking_code,
  venueName: row.venue_name,
  courtName: row.court_name,
  dateText: row.date_text,
  timeSlot: row.time_slot,
  rentedEquipments: row.rented_equipments || [],
  totalPaid: Number(row.total_paid),
  status: row.status || 'booked',
});

export const getBookings = async (req, res) => {
  const { userId, venueName, dateText } = req.query;

  try {
    let result;
    if (venueName && dateText) {
      result = await pool.query(
        `SELECT * FROM bookings
         WHERE venue_name = $1 AND date_text = $2 AND COALESCE(status, 'booked') != 'cancelled'
         ORDER BY created_at DESC`,
        [venueName, dateText]
      );
    } else if (userId) {
      result = await pool.query(
        'SELECT * FROM bookings WHERE user_id = $1 ORDER BY created_at DESC',
        [userId]
      );
    } else {
      result = await pool.query('SELECT * FROM bookings ORDER BY created_at DESC');
    }

    res.json({ success: true, data: result.rows.map(formatBooking) });
  } catch (err) {
    console.error('getBookings error:', err);
    res.status(500).json({ success: false, message: 'Gagal mengambil data booking' });
  }
};

export const createBooking = async (req, res) => {
  const {
    userId,
    bookingCode,
    venueName,
    courtName,
    dateText,
    timeSlot,
    selectedSlots = [],
    rentedEquipments = [],
    totalPaid,
  } = req.body;

  try {
    const existing = await pool.query(
      `SELECT id, time_slot FROM bookings
       WHERE venue_name = $1 AND court_name = $2 AND date_text = $3
       AND COALESCE(status, 'booked') != 'cancelled'`,
      [venueName, courtName, dateText]
    );

    const hasConflict = existing.rows.some((row) => {
      if (row.time_slot === timeSlot) return true;
      return Array.isArray(selectedSlots) && selectedSlots.some((s) => row.time_slot.includes(s));
    });

    if (hasConflict) {
      return res.status(409).json({
        success: false,
        message: 'Maaf, jadwal lapangan pada jam tersebut sudah dipesan pemain lain.',
      });
    }

    const id = `bkg-${Date.now()}`;
    const result = await pool.query(
      `INSERT INTO bookings (id, user_id, booking_code, venue_name, court_name, date_text, time_slot, rented_equipments, total_paid, status)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, 'booked')
       RETURNING *`,
      [
        id,
        userId || null,
        bookingCode,
        venueName,
        courtName,
        dateText,
        timeSlot,
        rentedEquipments,
        totalPaid,
      ]
    );

    res.status(201).json({ success: true, data: formatBooking(result.rows[0]) });
  } catch (err) {
    console.error('createBooking error:', err);
    res.status(500).json({ success: false, message: 'Gagal menyimpan booking' });
  }
};

export const checkInBooking = async (req, res) => {
  const { id } = req.params;
  const { userId } = req.body;

  try {
    const existing = await pool.query('SELECT * FROM bookings WHERE id = $1', [id]);
    if (existing.rows.length === 0) {
      return res.status(404).json({ success: false, message: 'E-Tiket tidak ditemukan' });
    }
    const current = existing.rows[0];
    if (userId && current.user_id && current.user_id !== userId) {
      return res.status(403).json({ success: false, message: 'Akses ditolak' });
    }
    if (current.status === 'cancelled') {
      return res.status(400).json({ success: false, message: 'Tiket sudah dibatalkan' });
    }

    const updated = await pool.query(
      `UPDATE bookings SET status = 'checked_in' WHERE id = $1 RETURNING *`,
      [id]
    );
    res.json({ success: true, data: formatBooking(updated.rows[0]) });
  } catch (err) {
    console.error('checkInBooking error:', err);
    res.status(500).json({ success: false, message: 'Gagal melakukan check-in' });
  }
};

export const cancelBooking = async (req, res) => {
  const { id } = req.params;
  const { userId } = req.body;

  try {
    const existing = await pool.query('SELECT * FROM bookings WHERE id = $1', [id]);
    if (existing.rows.length === 0) {
      return res.status(404).json({ success: false, message: 'E-Tiket tidak ditemukan' });
    }
    const current = existing.rows[0];
    if (userId && current.user_id && current.user_id !== userId) {
      return res.status(403).json({ success: false, message: 'Akses ditolak' });
    }
    if (current.status === 'checked_in') {
      return res.status(400).json({ success: false, message: 'Tiket yang sudah check-in tidak dapat dibatalkan' });
    }

    const updated = await pool.query(
      `UPDATE bookings SET status = 'cancelled' WHERE id = $1 RETURNING *`,
      [id]
    );
    res.json({ success: true, data: formatBooking(updated.rows[0]) });
  } catch (err) {
    console.error('cancelBooking error:', err);
    res.status(500).json({ success: false, message: 'Gagal membatalkan booking' });
  }
};