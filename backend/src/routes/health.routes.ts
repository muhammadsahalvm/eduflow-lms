import { Router, Request, Response } from 'express';
import { prisma } from '../config/prisma';
import { env } from '../config/env';

const router = Router();

const startedAt = new Date();

type DatabaseState = 'up' | 'down';

const pingDatabase = async (timeoutMs: number): Promise<DatabaseState> => {
  let timer: NodeJS.Timeout | undefined;
  try {
    await Promise.race([
      prisma.$runCommandRaw({ ping: 1 }),
      new Promise<never>((_resolve, reject) => {
        timer = setTimeout(
          () => reject(new Error(`Database ping exceeded ${timeoutMs}ms`)),
          timeoutMs
        );
        timer.unref?.();
      }),
    ]);
    return 'up';
  } catch {
    return 'down';
  } finally {
    if (timer) clearTimeout(timer);
  }
};

const basePayload = () => ({
  uptime: process.uptime(),
  timestamp: new Date().toISOString(),
  startedAt: startedAt.toISOString(),
  version: process.env.VERCEL_GIT_COMMIT_SHA ?? process.env.GIT_COMMIT_SHA ?? 'dev',
  environment: env.nodeEnv,
});

const noStore = (_req: Request, res: Response, next: () => void): void => {
  res.setHeader('Cache-Control', 'no-store, max-age=0');
  next();
};

router.use('/health', noStore);

/**
 * @swagger
 * /health/live:
 *   get:
 *     summary: Liveness probe
 *     tags: [Health]
 *     security: []
 *     responses:
 *       200:
 *         description: Process is alive
 */
router.get('/health/live', (_req, res) => {
  res.json({ status: 'ok', ...basePayload() });
});

/**
 * @swagger
 * /health/ready:
 *   get:
 *     summary: Readiness probe (checks database)
 *     tags: [Health]
 *     security: []
 *     responses:
 *       200:
 *         description: Database reachable
 *       503:
 *         description: Database unavailable
 */
router.get('/health/ready', async (_req, res) => {
  const database = await pingDatabase(env.healthCheckTimeoutMs);
  res.status(database === 'up' ? 200 : 503).json({
    status: database === 'up' ? 'ok' : 'degraded',
    database,
    ...basePayload(),
  });
});

/**
 * @swagger
 * /health:
 *   get:
 *     summary: Aggregate health check
 *     tags: [Health]
 *     security: []
 *     responses:
 *       200:
 *         description: Service healthy
 *       503:
 *         description: Service degraded
 */
router.get('/health', async (_req, res) => {
  const database = await pingDatabase(env.healthCheckTimeoutMs);
  res.status(database === 'up' ? 200 : 503).json({
    status: database === 'up' ? 'ok' : 'degraded',
    database,
    ...basePayload(),
  });
});

export default router;
