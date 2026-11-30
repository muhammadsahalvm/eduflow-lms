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
 * Liveness probe: the process is running and can serve HTTP. Never touches the
 * database, so it stays fast and does not flap during a database failover.
 */
router.get('/health/live', (_req, res) => {
  res.json({ status: 'ok', ...basePayload() });
});

/**
 * Readiness probe: the API can actually reach MongoDB. Returns 503 when the
 * database is unavailable so load balancers and uptime monitors take the
 * instance out of rotation.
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
 * Backwards-compatible aggregate health check used by the existing deploy docs
 * and uptime monitors. Bounded by HEALTH_CHECK_TIMEOUT_MS so it can never hang.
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
