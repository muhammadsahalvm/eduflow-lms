import express, { Express, Request, Response, NextFunction } from 'express';
import path from 'path';
import fs from 'fs';
import helmet from 'helmet';
import compression from 'compression';
import cookieParser from 'cookie-parser';
import morgan from 'morgan';
import swaggerUi from 'swagger-ui-express';
import { pinoHttp } from 'pino-http';
import { env } from './config/env';
import { swaggerSpec } from './config/swagger';
import { logger } from './utils/logger';
import { errorHandler } from './middleware/errorHandler';
import { notFound } from './middleware/notFound';
import { apiLimiter } from './middleware/rateLimiter';
import { UPLOAD_DIR } from './services/upload.service';
import authRoutes from './routes/auth.routes';
import healthRoutes from './routes/health.routes';
import adminRoutes from './routes/admin.routes';
import mentorRoutes from './routes/mentor.routes';
import studentRoutes from './routes/student.routes';
import commonRoutes from './routes/common.routes';

export const createApp = (): Express => {
  const app = express();

  app.disable('x-powered-by');
  app.set('trust proxy', 1);

  const strictHelmet = helmet({
    crossOriginResourcePolicy: { policy: 'cross-origin' },
    contentSecurityPolicy: {
      directives: {
        defaultSrc: ["'self'"],
        frameSrc: ["'self'", 'https://drive.google.com', 'https://www.youtube.com'],
      },
    },
  });

  // Flutter web loads CanvasKit from gstatic and compiles WebAssembly, so its
  // documents need a wider CSP than the React app. Keep the strict policy on
  // every other route, including the API and React shell.
  const flutterHelmet = helmet({
    crossOriginResourcePolicy: { policy: 'cross-origin' },
    contentSecurityPolicy: {
      directives: {
        defaultSrc: ["'self'"],
        baseUri: ["'self'"],
        connectSrc: ["'self'", 'https://www.gstatic.com', 'https://fonts.gstatic.com'],
        fontSrc: ["'self'", 'https://fonts.gstatic.com', 'data:'],
        formAction: ["'self'"],
        frameAncestors: ["'self'"],
        frameSrc: ["'self'", 'https://drive.google.com', 'https://www.youtube.com'],
        imgSrc: ["'self'", 'data:'],
        objectSrc: ["'none'"],
        scriptSrc: ["'self'", 'https://www.gstatic.com', "'unsafe-eval'"],
        scriptSrcAttr: ["'none'"],
        styleSrc: ["'self'", 'https://fonts.googleapis.com', "'unsafe-inline'"],
        workerSrc: ["'self'", 'blob:'],
      },
    },
  });

  app.use((req: Request, res: Response, next: NextFunction) => {
    if (req.path.startsWith('/mobile/')) {
      flutterHelmet(req, res, next);
      return;
    }
    strictHelmet(req, res, next);
  });
  app.use((req: Request, res: Response, next: NextFunction) => {
    const origin = req.headers.origin;
    if (origin) {
      const sameOrigin = origin === `${req.protocol}://${req.get('host')}`;
      let localDevOrigin = false;
      try {
        const url = new URL(origin);
        localDevOrigin =
          url.protocol === 'http:' &&
          (url.hostname === 'localhost' ||
            url.hostname === '127.0.0.1' ||
            url.hostname === '::1');
      } catch {
        localDevOrigin = false;
      }
      const allowed = sameOrigin || localDevOrigin || env.corsOrigins.includes(origin);
      if (!allowed) {
        res.status(403).json({ success: false, message: 'Not allowed by CORS' });
        return;
      }
      res.setHeader('Access-Control-Allow-Origin', origin);
      res.setHeader('Access-Control-Allow-Credentials', 'true');
      res.setHeader('Access-Control-Allow-Methods', 'GET, POST, PUT, PATCH, DELETE, OPTIONS');
      res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');
      res.setHeader('Vary', 'Origin');
      if (req.method === 'OPTIONS') {
        res.status(204).end();
        return;
      }
    }
    next();
  });
  app.use(compression());
  app.use(express.json({ limit: '10mb' }));
  app.use(express.urlencoded({ extended: true, limit: '10mb' }));
  app.use(cookieParser());
  // Morgan's human-readable log is useful in development, but production uses
  // the structured pino request logger so logs stay machine-parseable.
  if (!env.isProduction) {
    app.use(morgan('dev'));
  }
  app.use(
    pinoHttp({
      logger,
      // Do not emit a log line for every uptime probe.
      autoLogging: {
        ignore: (req) => {
          const url = req.url ?? '';
          return url.startsWith('/api/health');
        },
      },
    })
  );

  app.use('/api', apiLimiter);

  // Swagger docs are useful for API consumers but should not be exposed by
  // default in hardened deployments. Set API_DOCS_ENABLED=false to disable.
  if (env.docsEnabled) {
    app.use(
      '/api/docs',
      swaggerUi.serve,
      swaggerUi.setup(swaggerSpec, {
        customSiteTitle: 'EduFlow LMS API Docs',
      })
    );
  }

  // Routes
  app.use('/api', healthRoutes);
  app.use('/api/auth', authRoutes);
  app.use('/api/admin', adminRoutes);
  app.use('/api/mentor', mentorRoutes);
  app.use('/api/student', studentRoutes);
  app.use('/api', commonRoutes);

  // Local file fallback when Cloudinary is not configured. On Vercel this
  // points at /tmp and is not persistent; configure Cloudinary for uploads.
  if (fs.existsSync(UPLOAD_DIR)) {
    app.use('/uploads', express.static(UPLOAD_DIR));
  }

  // Production: serve the built React app and fall back to index.html for
  // client-side routes (SPA). API/upload routes are excluded so unknown
  // endpoints still 404 as JSON via the notFound middleware.
  if (env.nodeEnv === 'production') {
    const frontendDist = process.env.VERCEL
      ? path.join(process.cwd(), 'public')
      : path.join(process.cwd(), '..', 'frontend', 'dist');
    if (fs.existsSync(frontendDist)) {
      app.use(express.static(frontendDist, { index: 'index.html' }));
      app.use((req: Request, res: Response, next: NextFunction) => {
        if (
          req.method === 'GET' &&
          !req.path.startsWith('/api') &&
          !req.path.startsWith('/uploads')
        ) {
          res.sendFile(path.join(frontendDist, 'index.html'));
          return;
        }
        next();
      });
    } else {
      logger.warn(`frontend dist not found at ${frontendDist}; API-only mode`);
    }
  }

  app.use(notFound);
  app.use(errorHandler);

  return app;
};
