#!/usr/bin/env node
/**
 * One-command bootstrap for a fresh EduFlow LMS machine.
 *
 *   npm run setup       # install, configure, sync the database, seed demo data
 *   npm run setup:dev   # the same, then start backend + web frontend
 *
 * The script is idempotent: it is safe to run again after pulling changes.
 * Flags:
 *   --dev            start `npm run dev` when setup finishes
 *   --skip-install   do not run `npm install`
 *   --skip-seed      do not load the demo accounts
 */
import { spawnSync } from 'node:child_process';
import { randomBytes } from 'node:crypto';
import {
  copyFileSync,
  existsSync,
  readFileSync,
  writeFileSync,
} from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const args = process.argv.slice(2);
const isWindows = process.platform === 'win32';
const npm = isWindows ? 'npm.cmd' : 'npm';
const envFile = path.join(root, 'backend/.env');
const envExample = path.join(root, '.env.example');

const log = (step, message) => console.log(`\n\u25b8 ${step}: ${message}`);
const sleep = (ms) =>
  Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);
const skipInstall = args.includes('--skip-install');
const skipSeed = args.includes('--skip-seed');
const startDev = args.includes('--dev');

function run(command, commandArgs, options = {}) {
  return spawnSync(command, commandArgs, {
    cwd: root,
    stdio: 'inherit',
    shell: isWindows,
    ...options,
  });
}

function runOk(command, commandArgs, options = {}) {
  return run(command, commandArgs, options).status === 0;
}

function mustRun(command, commandArgs, label) {
  const result = run(command, commandArgs);
  if (result.status !== 0) {
    console.error(`\n\u2716 ${label} failed. See the output above for details.`);
    process.exit(result.status ?? 1);
  }
}

function readEnv() {
  return existsSync(envFile) ? readFileSync(envFile, 'utf8') : '';
}

function writeEnvValue(contents, key, value) {
  const line = `${key}=${value}`;
  const pattern = new RegExp(`^${key}=.*$`, 'm');
  return pattern.test(contents)
    ? contents.replace(pattern, line)
    : `${contents.trimEnd()}\n${line}\n`;
}

function ensureEnvFile() {
  log('Env', 'checking backend/.env');
  if (!existsSync(envFile)) {
    if (!existsSync(envExample)) {
      console.error('\u2716 .env.example is missing. Cannot create backend/.env.');
      process.exit(1);
    }
    copyFileSync(envExample, envFile);
    console.log('   created backend/.env from .env.example');
  }

  let contents = readEnv();
  const needsAccess = /JWT_ACCESS_SECRET=replace-with/.test(contents);
  const needsRefresh = /JWT_REFRESH_SECRET=replace-with/.test(contents);
  if (needsAccess) {
    contents = writeEnvValue(contents, 'JWT_ACCESS_SECRET', randomBytes(48).toString('hex'));
  }
  if (needsRefresh) {
    contents = writeEnvValue(contents, 'JWT_REFRESH_SECRET', randomBytes(48).toString('hex'));
  }
  if (needsAccess || needsRefresh) {
    writeFileSync(envFile, contents);
    console.log('   generated unique JWT secrets');
  }
}

function dockerAvailable() {
  return runOk('docker', ['--version'], { stdio: 'ignore' });
}

function waitForMongo() {
  log('Database', 'waiting for the Docker MongoDB replica set');
  for (let attempt = 0; attempt < 30; attempt += 1) {
    const result = spawnSync(
      'docker',
      [
        'compose',
        'exec',
        '-T',
        'mongo',
        'mongosh',
        '--quiet',
        '--eval',
        'rs.status().ok',
      ],
      { cwd: root, encoding: 'utf8', shell: isWindows }
    );
    if (result.status === 0 && result.stdout.includes('1')) {
      console.log('   MongoDB replica set is ready');
      return true;
    }
    // The mongo-init container also needs a few seconds to call rs.initiate().
    sleep(2000);
  }
  return false;
}

function useDockerDatabase() {
  if (!dockerAvailable()) {
    console.error(
      '\n\u2716 MongoDB is unreachable and Docker is not installed.\n' +
        '   Install Docker Desktop, or set a working DATABASE_URL in backend/.env,\n' +
        '   then run `npm run setup` again.'
    );
    return false;
  }

  log(
    'Database',
    'the configured database is unreachable — starting a local MongoDB (Docker)'
  );
  mustRun('docker', ['compose', 'up', '-d'], 'docker compose up -d');
  if (!waitForMongo()) {
    console.error('\n\u2716 MongoDB did not become ready. Check `docker compose logs mongo`.');
    return false;
  }

  const updated = writeEnvValue(
    readEnv(),
    'DATABASE_URL',
    'mongodb://127.0.0.1:27017/eduflow?replicaSet=rs0'
  );
  writeFileSync(envFile, updated);
  console.log('   backend/.env now points at the local MongoDB replica set');
  return true;
}

function syncDatabase() {
  log('Database', 'syncing the Prisma schema');
  let ok = runOk(npm, ['run', 'db:push']);

  if (!ok) {
    if (!useDockerDatabase()) return false;
    log('Database', 'retrying the schema sync against local MongoDB');
    ok = runOk(npm, ['run', 'db:push']);
  }
  return ok;
}

function main() {
  const major = Number(process.versions.node.split('.')[0]);
  if (Number.isNaN(major) || major < 20) {
    console.error(
      `\n\u2716 Node.js 20 or newer is required. This machine has ${process.version}.\n` +
        '   Install the current LTS from https://nodejs.org and run the command again.'
    );
    process.exit(1);
  }
  console.log(`\u25b8 Node.js ${process.version} detected`);

  ensureEnvFile();

  if (!skipInstall) {
    if (!existsSync(path.join(root, 'node_modules')) || args.includes('--install')) {
      log('Dependencies', 'installing workspaces (this can take a few minutes)');
      mustRun(npm, ['install'], 'npm install');
    } else {
      log('Dependencies', 'node_modules already present (use --install to refresh)');
    }
  }

  log('Prisma', 'generating the database client');
  mustRun(npm, ['run', 'db:generate'], 'prisma generate');

  if (!syncDatabase()) {
    console.error(
      '\n\u2716 Could not sync the database.\n' +
        '   Check DATABASE_URL in backend/.env. For a local database run:\n' +
        '     npm run docker:up && npm run db:push'
    );
    process.exit(1);
  }

  if (!skipSeed) {
    log('Seed', 'creating the admin and demo accounts');
    mustRun(npm, ['run', 'db:seed'], 'database seed');
  }

  console.log(`
\u2714 Setup complete.

  Web app      http://localhost:5173
  API          http://localhost:5000/api
  API docs     http://localhost:5000/api/docs

  Demo logins
    Admin      admin@eduflow.app / Admin@123
    Mentor     mentor.john@eduflow.app / Mentor@123
    Student    student.alice@eduflow.app / Student@123
`);

  if (startDev) {
    log('Dev', 'starting backend and web frontend (Ctrl+C to stop)');
    const result = run(npm, ['run', 'dev']);
    process.exit(result.status ?? 0);
  }

  console.log('Start the app with: npm run dev\n');
}

main();
