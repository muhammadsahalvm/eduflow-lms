import { createApp } from './app';
import { env } from './config/env';
import { prisma } from './config/prisma';
import { logger } from './utils/logger';

const app = createApp();

const server = app.listen(env.port, () => {
  logger.info(`EduFlow LMS API listening on http://localhost:${env.port}`);
  logger.info(`Environment: ${env.nodeEnv}`);
  if (env.docsEnabled) {
    logger.info(`Swagger docs available at http://localhost:${env.port}/api/docs`);
  }
});

// Bound slow/abusive connections. Uploads are streamed via multer, which has
// its own per-file limits, so a generous request timeout is safe here.
server.requestTimeout = 120_000;
server.headersTimeout = 65_000;
server.keepAliveTimeout = 65_000;

const verifyDatabase = async (): Promise<void> => {
  const timeout = 10_000;
  let timer: NodeJS.Timeout | undefined;
  try {
    await Promise.race([
      prisma.$runCommandRaw({ ping: 1 }),
      new Promise<never>((_resolve, reject) => {
        timer = setTimeout(() => reject(new Error(`Database ping exceeded ${timeout}ms`)), timeout);
        timer.unref?.();
      }),
    ]);
    logger.info('Database connection verified.');
  } catch (error) {
    // Do not crash-loop on a transient database outage; readiness probes will
    // report the failure and the process can recover when the database returns.
    logger.error({ err: error }, 'Database is not reachable at startup.');
  } finally {
    if (timer) clearTimeout(timer);
  }
};

let shuttingDown = false;

const shutdown = (signal: string, exitCode = 0): void => {
  if (shuttingDown) return;
  shuttingDown = true;
  logger.info(`${signal} received, shutting down gracefully...`);

  const forceExit = setTimeout(() => {
    logger.error('Graceful shutdown timed out; forcing exit.');
    process.exit(1);
  }, env.shutdownTimeoutMs);
  forceExit.unref();

  // Stop accepting new connections and release idle keep-alive sockets so a
  // rolling deploy does not wait for browsers to close their pooled connections.
  server.closeIdleConnections?.();

  server.close(async (error) => {
    if (error) {
      logger.error({ err: error }, 'Error while closing the HTTP server.');
    }
    try {
      await prisma.$disconnect();
      logger.info('Database connection closed.');
    } catch (disconnectError) {
      logger.error({ err: disconnectError }, 'Error while disconnecting Prisma.');
    }
    clearTimeout(forceExit);
    logger.info('Server closed.');
    process.exit(exitCode);
  });
};

process.on('SIGTERM', () => shutdown('SIGTERM'));
process.on('SIGINT', () => shutdown('SIGINT'));

process.on('unhandledRejection', (reason) => {
  logger.error({ err: reason }, 'Unhandled promise rejection.');
  shutdown('unhandledRejection', 1);
});

process.on('uncaughtException', (error) => {
  logger.fatal({ err: error }, 'Uncaught exception.');
  shutdown('uncaughtException', 1);
});

void verifyDatabase();
