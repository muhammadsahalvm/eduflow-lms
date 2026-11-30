import { Request } from 'express';
import rateLimit from 'express-rate-limit';
import { env } from '../config/env';

const isProbe = (req: Request): boolean =>
  req.path === '/health' ||
  req.path.startsWith('/health/') ||
  req.path === '/docs' ||
  req.path.startsWith('/docs/');

export const apiLimiter = rateLimit({
  windowMs: env.rateLimit.windowMs,
  max: env.rateLimit.max,
  standardHeaders: true,
  legacyHeaders: false,
  // Health checks are hit frequently by uptime monitors and load balancers.
  // They should never consume a user's request budget.
  skip: isProbe,
  // If the rate-limit store itself fails, let traffic through rather than
  // turning a monitoring hiccup into a full outage.
  passOnStoreError: true,
  message: {
    success: false,
    message: 'Too many requests, please try again later.',
  },
});

export const authLimiter = rateLimit({
  windowMs: env.rateLimit.windowMs,
  max: env.rateLimit.loginMax,
  standardHeaders: true,
  legacyHeaders: false,
  passOnStoreError: true,
  message: {
    success: false,
    message: 'Too many login attempts, please try again later.',
  },
});
