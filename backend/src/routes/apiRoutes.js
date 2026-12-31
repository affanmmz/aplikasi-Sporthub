import express from 'express';
import * as authController from '../controllers/authController.js';
import * as venueController from '../controllers/venueController.js';
import * as socialController from '../controllers/socialController.js';
import { authenticateToken, requireRole } from '../middleware/authMiddleware.js';
import { createRateLimiter } from '../middleware/rateLimitMiddleware.js';
import { validateBody } from '../middleware/validateMiddleware.js';

const authLimiter = createRateLimiter({
  windowMs: Number(process.env.RATE_LIMIT_WINDOW_MS) || 15 * 60 * 1000,
  max: Number(process.env.RATE_LIMIT_MAX) || 10,
});

const router = express.Router();

// Health check
router.get('/health', (req, res) => {
  res.json({ status: 'OK', message: 'SportHub API is running' });
});

// Auth routes
router.post('/auth/register', authLimiter, authController.register);
router.post('/auth/login', authLimiter, authController.login);
router.post('/auth/forgot-password', authLimiter, authController.forgotPassword);
router.post('/auth/reset-password', authLimiter, authController.resetPassword);
router.post('/auth/logout', authenticateToken, authController.logout);
router.get('/auth/me', authenticateToken, authController.getMe);
router.put('/auth/preferences', authenticateToken, authController.updatePreferences);

// Venue & Booking routes
router.get('/venues', venueController.getVenues);
router.get('/bookings', authenticateToken, venueController.getBookings);
router.post(
  '/bookings',
  authenticateToken,
  validateBody({
    venueName: { required: true, type: 'string' },
    dateText: { required: true, type: 'string' },
    timeSlot: { required: true, type: 'string' },
    totalPaid: { type: 'number', min: 0 },
  }),
  venueController.createBooking
);
router.patch('/bookings/:id/checkin', authenticateToken, venueController.checkInBooking);
router.patch('/bookings/:id/cancel', authenticateToken, venueController.cancelBooking);

// Admin Venue routes
router.post(
  '/admin/venues',
  authenticateToken,
  requireRole('venue_admin'),
  validateBody({
    name: { required: true, type: 'string' },
    sport: { required: true, type: 'string' },
    price: { type: 'number', min: 0 },
  }),
  venueController.createVenue
);
router.get('/admin/bookings', authenticateToken, requireRole('venue_admin'), venueController.getAdminVenueBookings);
router.post(
  '/admin/checkin-code',
  authenticateToken,
  requireRole('venue_admin'),
  validateBody({
    bookingCode: { required: true, type: 'string' },
  }),
  venueController.verifyTicketByCode
);

// Community routes
router.get('/communities', socialController.getCommunities);
router.post('/communities', authenticateToken, socialController.createCommunity);
router.post('/communities/:id/join', authenticateToken, socialController.joinCommunity);
router.get('/communities/:id/messages', authenticateToken, socialController.getCommunityMessages);
router.post('/communities/:id/messages', authenticateToken, socialController.sendCommunityMessage);

// Challenge & Sparring routes
router.get('/challenges', socialController.getChallenges);
router.post('/challenges', authenticateToken, socialController.createChallenge);
router.patch('/challenges/:id/accept', authenticateToken, socialController.acceptChallenge);
router.delete('/challenges/:id', authenticateToken, socialController.deleteChallenge);
router.get('/challenges/:id/messages', authenticateToken, socialController.getChallengeMessages);
router.post('/challenges/:id/messages', authenticateToken, socialController.sendChallengeMessage);

export default router;