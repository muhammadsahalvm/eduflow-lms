import { Router } from 'express';
import * as common from '../controllers/common.controller';
import { authenticate } from '../middleware/auth';
import { uploadImage } from '../middleware/upload';
import { z } from 'zod';
import { validate } from '../middleware/validate';

const router = Router();

const profileSchema = z.object({
  firstName: z.string().trim().min(1).optional(),
  lastName: z.string().trim().min(1).optional(),
  phone: z.string().optional(),
  address: z.string().optional(),
});

/**
 * @swagger
 * /profile:
 *   patch:
 *     summary: Update own profile
 *     tags: [Common]
 *     security: [{ bearerAuth: [] }]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             properties:
 *               firstName: { type: string }
 *               lastName: { type: string }
 *               phone: { type: string }
 *               address: { type: string }
 *     responses:
 *       200: { description: Profile updated }
 *       401: { $ref: '#/components/responses/Unauthorized' }
 */
/**
 * @swagger
 * /profile:
 *   patch:
 *     summary: Update Profile
 *     tags: [Common]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             additionalProperties: true
 *     responses:
 *       200:
 *         description: Success
 *       400:
 *         $ref: '#/components/responses/ValidationError'
 *       401:
 *         $ref: '#/components/responses/Unauthorized'
 *       403:
 *         $ref: '#/components/responses/Forbidden'
 */
router.patch('/profile', authenticate, validate(profileSchema), common.updateProfile);

/**
 * @swagger
 * /profile/picture:
 *   post:
 *     summary: Upload profile picture
 *     tags: [Common]
 *     security: [{ bearerAuth: [] }]
 *     requestBody:
 *       required: true
 *       content:
 *         multipart/form-data:
 *           schema:
 *             type: object
 *             required: [image]
 *             properties:
 *               image: { type: string, format: binary }
 *     responses:
 *       200: { description: Profile picture uploaded }
 *       401: { $ref: '#/components/responses/Unauthorized' }
 */
router.post(
  '/profile/picture',
  authenticate,
  uploadImage.single('image'),
  common.uploadProfilePicture
);

/**
 * @swagger
 * /search:
 *   get:
 *     summary: Global search
 *     tags: [Common]
 *     security: [{ bearerAuth: [] }]
 *     parameters:
 *       - in: query
 *         name: q
 *         schema: { type: string }
 *         description: Search query
 *     responses:
 *       200: { description: Search results }
 *       401: { $ref: '#/components/responses/Unauthorized' }
 */
router.get('/search', authenticate, common.globalSearch);

export default router;
