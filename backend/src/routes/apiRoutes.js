import express from 'express';
import {
  getMe,
  loginOrRegister,
  registerUser,
  updatePreferences,
} from '../controllers/authController.js';
import {
  getVenues,
  getBookings,
  createBooking,
  checkInBooking,
  cancelBooking,
} from '../controllers/venueController.js';
import {
  getCommunities,
  createCommunity,
  joinCommunity,
  getCommunityMessages,
  sendCommunityMessage,
  getChallenges,
  createChallenge,
  acceptChallenge,
  deleteChallenge,
  getChallengeMessages,
  sendChallengeMessage,
} from '../controllers/socialController.js';

const router = express.Router();

router.get('/health', (req, res) => {
  res.json({ status: 'ok', timestamp: new Date().toISOString() });
});

router.get('/auth/me', getMe);
router.post('/auth/register', registerUser);
router.post('/auth/login', loginOrRegister);
router.put('/auth/preferences', updatePreferences);

router.get('/venues', getVenues);
router.get('/bookings', getBookings);
router.post('/bookings', createBooking);
router.patch('/bookings/:id/checkin', checkInBooking);
router.patch('/bookings/:id/cancel', cancelBooking);

router.get('/communities', getCommunities);
router.post('/communities', createCommunity);
router.post('/communities/:id/join', joinCommunity);
router.get('/communities/:id/messages', getCommunityMessages);
router.post('/communities/:id/messages', sendCommunityMessage);

router.get('/challenges', getChallenges);
router.post('/challenges', createChallenge);
router.patch('/challenges/:id/accept', acceptChallenge);
router.delete('/challenges/:id', deleteChallenge);
router.get('/challenges/:id/messages', getChallengeMessages);
router.post('/challenges/:id/messages', sendChallengeMessage);

export default router;