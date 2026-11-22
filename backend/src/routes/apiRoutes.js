import express from 'express';
import { loginOrRegister, updatePreferences } from '../controllers/authController.js';
import { getVenues, getBookings, createBooking } from '../controllers/venueController.js';
import {
  getCommunities,
  createCommunity,
  getChallenges,
  createChallenge,
} from '../controllers/socialController.js';

const router = express.Router();

// Health Check
router.get('/health', (req, res) => {
  res.json({ status: 'ok', timestamp: new Date().toISOString() });
});

// Auth & User
router.post('/auth/login', loginOrRegister);
router.put('/auth/preferences', updatePreferences);

// Venues & Bookings
router.get('/venues', getVenues);
router.get('/bookings', getBookings);
router.post('/bookings', createBooking);

// Communities & Challenges
router.get('/communities', getCommunities);
router.post('/communities', createCommunity);
router.get('/challenges', getChallenges);
router.post('/challenges', createChallenge);

export default router;