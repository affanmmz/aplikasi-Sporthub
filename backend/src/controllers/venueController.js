import { nanoid } from 'nanoid';
import pool from '../config/db.js';

export const getVenues = async (req, res) => {
  try {
    const result = await pool.query('SELECT * FROM venues ORDER BY name ASC');
    const formatted = result.rows.map((v) => ({
      id: v.id,
      name: v.name,
      sport: v.sport,
      city: v.city,
      address: v.address,
      hours: v.hours,
      price: v.price,
      rating: v.rating,
      lat: v.lat,
      lng: v.lng,
      courtName: v.court_name,
      bookedSlots: v.booked_slots || [],
      equipments: v.equipments || [],
    }));

    res.json({ data: formatted });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};

export const getBookings = async (req, res) => {
  try {
    const result = await pool.query('SELECT * FROM bookings ORDER BY created_at DESC');
    const formatted = result.rows.map((b) => ({
      id: b.id,
      bookingCode: b.booking_code,
      venueName: b.venue_name,
      courtName: b.court_name,
      dateText: b.date_text,
      timeSlot: b.time_slot,
      rentedEquipments: b.rented_equipments || [],
      totalPaid: b.total_paid,
      status: b.status,
    }));

    res.json({ data: formatted });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};

export const createBooking = async (req, res) => {
  try {
    const {
      userId,
      venueId,
      venueName,
      courtName,
      dateText,
      timeSlot,
      selectedSlots,
      rentedEquipments,
      totalPaid,
    } = req.body;

    const id = nanoid(16);
    const bookingCode = `SH-${Date.now().toString().slice(-6)}`;

    const inserted = await pool.query(
      `INSERT INTO bookings (id, booking_code, user_id, venue_name, court_name, date_text, time_slot, rented_equipments, total_paid)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
       RETURNING *`,
      [
        id,
        bookingCode,
        userId || null,
        venueName,
        courtName,
        dateText,
        timeSlot,
        rentedEquipments || [],
        totalPaid,
      ]
    );

    // Otomatis kunci slot jam yang baru dipesan pada tabel venues
    if (venueId && Array.isArray(selectedSlots) && selectedSlots.length > 0) {
      await pool.query(
        `UPDATE venues
         SET booked_slots = array_cat(booked_slots, $1::text[])
         WHERE id = $2`,
        [selectedSlots, venueId]
      );
    }

    const row = inserted.rows[0];
    res.status(201).json({
      data: {
        id: row.id,
        bookingCode: row.booking_code,
        venueName: row.venue_name,
        courtName: row.court_name,
        dateText: row.date_text,
        timeSlot: row.time_slot,
        rentedEquipments: row.rented_equipments || [],
        totalPaid: row.total_paid,
        status: row.status,
      },
    });
  } catch (err) {
    res.status(500).json({ message: err.message });
  }
};