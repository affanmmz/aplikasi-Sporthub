import express from 'express';
import * as authController from '../controllers/authController.js';
import * as venueController from '../controllers/venueController.js';
import * as socialController from '../controllers/socialController.js';

const router = express.Router();

// Health check
router.get('/health', (req, res) => {
  res.json({ status: 'OK', message: 'SportHub API is running' });
});

// Auth routes
router.post('/auth/register', authController.register);
router.post('/auth/login', authController.login);
router.get('/auth/me', authController.getMe);
router.put('/auth/preferences', authController.updatePreferences);

// Venue & Booking routes
router.get('/venues', venueController.getVenues);
router.get('/bookings', venueController.getBookings);
router.post('/bookings', venueController.createBooking);
router.patch('/bookings/:id/checkin', venueController.checkInBooking);
router.patch('/bookings/:id/cancel', venueController.cancelBooking);

// Admin Venue routes
router.post('/admin/venues', venueController.createVenue);
router.get('/admin/bookings', venueController.getAdminVenueBookings);
router.post('/admin/checkin-code', venueController.verifyTicketByCode);

// Community routes
router.get('/communities', socialController.getCommunities);
router.post('/communities', socialController.createCommunity);
router.post('/communities/:id/join', socialController.joinCommunity);
router.get('/communities/:id/messages', socialController.getCommunityMessages);
router.post('/communities/:id/messages', socialController.sendCommunityMessage);

// Challenge & Sparring routes
router.get('/challenges', socialController.getChallenges);
router.post('/challenges', socialController.createChallenge);
router.patch('/challenges/:id/accept', socialController.acceptChallenge);
router.delete('/challenges/:id', socialController.deleteChallenge);
router.get('/challenges/:id/messages', socialController.getChallengeMessages);
router.post('/challenges/:id/messages', socialController.sendChallengeMessage);

export default router;