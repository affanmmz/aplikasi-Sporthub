import express from 'express';
import { loginOrRegister, registerUser, updatePreferences } from '../controllers/authController.js';
import { getVenues, getBookings, createBooking } from '../controllers/venueController.js';
import {
  getCommunities,
  createCommunity,
  joinCommunity,
  getCommunityMessages,
  sendCommunityMessage,
  getChallenges,
  createChallenge,
} from '../controllers/socialController.js';

const router = express.Router();

router.get('/health', (req, res) => {
  res.json({ status: 'ok', timestamp: new Date().toISOString() });
});

router.post('/auth/register', registerUser);
router.post('/auth/login', loginOrRegister);
router.put('/auth/preferences', updatePreferences);

router.get('/venues', getVenues);
router.get('/bookings', getBookings);
router.post('/bookings', createBooking);

router.get('/communities', getCommunities);
router.post('/communities', createCommunity);
router.post('/communities/:id/join', joinCommunity);
router.get('/communities/:id/messages', getCommunityMessages);
router.post('/communities/:id/messages', sendCommunityMessage);

router.get('/challenges', getChallenges);
router.post('/challenges', createChallenge);

export default router;