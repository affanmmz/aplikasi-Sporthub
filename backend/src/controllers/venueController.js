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

export const getBookings = async (req, res) => {
  const { userId } = req.query;

  try {
    let result;
    if (userId) {
      result = await pool.query(
        'SELECT * FROM bookings WHERE user_id = $1 ORDER BY created_at DESC',
        [userId]
      );
    } else {
      result = await pool.query('SELECT * FROM bookings ORDER BY created_at DESC');
    }

    const formatted = result.rows.map((row) => ({
      id: row.id,
      userId: row.user_id,
      bookingCode: row.booking_code,
      venueName: row.venue_name,
      courtName: row.court_name,
      dateText: row.date_text,
      timeSlot: row.time_slot,
      rentedEquipments: row.rented_equipments || [],
      totalPaid: Number(row.total_paid),
    }));

    res.json({ success: true, data: formatted });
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
    rentedEquipments = [],
    totalPaid,
  } = req.body;

  try {
    const id = `bkg-${Date.now()}`;
    const result = await pool.query(
      `INSERT INTO bookings (id, user_id, booking_code, venue_name, court_name, date_text, time_slot, rented_equipments, total_paid)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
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

    const row = result.rows[0];
    res.status(201).json({
      success: true,
      data: {
        id: row.id,
        userId: row.user_id,
        bookingCode: row.booking_code,
        venueName: row.venue_name,
        courtName: row.court_name,
        dateText: row.date_text,
        timeSlot: row.time_slot,
        rentedEquipments: row.rented_equipments || [],
        totalPaid: Number(row.total_paid),
      },
    });
  } catch (err) {
    console.error('createBooking error:', err);
    res.status(500).json({ success: false, message: 'Gagal menyimpan booking' });
  }
};