import { config } from 'dotenv';

config();

type NodeEnv = 'development' | 'test' | 'production';

const nodeEnv = (process.env.NODE_ENV ?? 'development') as NodeEnv;
const isProduction = nodeEnv === 'production';
const isTest = nodeEnv === 'test';

const intFromEnv = (value: string | undefined, fallback: number): number => {
  const parsed = Number.parseInt(value ?? '', 10);
  return Number.isFinite(parsed) ? parsed : fallback;
};

const PLACEHOLDER_SECRET = /(change[-_ ]?me|replace[-_ ]?with|your[-_ ]|example|placeholder)/i;

/**
 * Production must never boot with development secrets or a missing database
 * URL. Fail loudly at startup instead of serving traffic with unsafe defaults.
 */
const assertProductionConfig = (): void => {
  if (!isProduction) return;

  const problems: string[] = [];

  if (!process.env.DATABASE_URL?.trim()) {
    problems.push('DATABASE_URL is required');
  }

  const secrets = {
    JWT_ACCESS_SECRET: process.env.JWT_ACCESS_SECRET?.trim() ?? '',
    JWT_REFRESH_SECRET: process.env.JWT_REFRESH_SECRET?.trim() ?? '',
  };

  for (const [key, value] of Object.entries(secrets)) {
    if (!value) {
      problems.push(`${key} is required`);
      continue;
    }
    if (value.length < 32) {
      problems.push(`${key} must be at least 32 characters long`);
    }
    if (PLACEHOLDER_SECRET.test(value)) {
      problems.push(`${key} still contains a placeholder value`);
    }
  }

  if (secrets.JWT_ACCESS_SECRET && secrets.JWT_ACCESS_SECRET === secrets.JWT_REFRESH_SECRET) {
    problems.push('JWT_ACCESS_SECRET and JWT_REFRESH_SECRET must be different');
  }

  if (problems.length > 0) {
    throw new Error(
      `[config] Refusing to start in production:\n- ${problems.join('\n- ')}\n` +
        'Set these in the hosting provider (for Vercel: Project → Settings → Environment Variables).'
    );
  }
};

assertProductionConfig();

export const env = {
  nodeEnv,
  isProduction,
  isDevelopment: nodeEnv === 'development',
  isTest,
  port: intFromEnv(process.env.PORT, 5000),
  databaseUrl: process.env.DATABASE_URL ?? '',
  clientUrl: process.env.CLIENT_URL ?? 'http://localhost:5173',
  apiUrl: process.env.API_URL ?? 'http://localhost:5000/api',
  docsEnabled: process.env.API_DOCS_ENABLED !== 'false',
  jwt: {
    accessSecret: process.env.JWT_ACCESS_SECRET ?? 'access-secret-change-me',
    refreshSecret: process.env.JWT_REFRESH_SECRET ?? 'refresh-secret-change-me',
    accessExpiresIn: process.env.JWT_ACCESS_EXPIRES_IN ?? '15m',
    refreshExpiresIn: process.env.JWT_REFRESH_EXPIRES_IN ?? '7d',
  },
  cloudinary: {
    cloudName: process.env.CLOUDINARY_CLOUD_NAME ?? '',
    apiKey: process.env.CLOUDINARY_API_KEY ?? '',
    apiSecret: process.env.CLOUDINARY_API_SECRET ?? '',
    uploadPreset: process.env.CLOUDINARY_UPLOAD_PRESET ?? '',
  },
  smtp: {
    host: process.env.SMTP_HOST ?? 'smtp.gmail.com',
    port: intFromEnv(process.env.SMTP_PORT, 587),
    user: process.env.SMTP_USER ?? '',
    pass: process.env.SMTP_PASS ?? '',
    from: process.env.MAIL_FROM ?? 'EduFlow LMS <no-reply@eduflow.app>',
  },
  corsOrigins: (process.env.CORS_ORIGINS ?? 'http://localhost:5173,http://localhost:19010')
    .split(',')
    .map((o) => o.trim())
    .filter(Boolean),
  rateLimit: {
    windowMs: intFromEnv(process.env.RATE_LIMIT_WINDOW_MS, 900_000),
    max: intFromEnv(process.env.RATE_LIMIT_MAX, 300),
    loginMax: intFromEnv(process.env.LOGIN_RATE_LIMIT_MAX, 10),
  },
  shutdownTimeoutMs: intFromEnv(process.env.SHUTDOWN_TIMEOUT_MS, 10_000),
  healthCheckTimeoutMs: intFromEnv(process.env.HEALTH_CHECK_TIMEOUT_MS, 5_000),
} as const;
