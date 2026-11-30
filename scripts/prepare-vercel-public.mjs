import { access, cp, mkdir, rm } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const publicDir = path.join(root, "public");
const reactDist = path.join(root, "frontend", "dist");
const flutterDist = path.join(root, "mobile", "build", "web-prod");

async function assertExists(dir, label) {
  try {
    await access(dir);
  } catch {
    throw new Error(
      `${label} not found at ${dir}. Build the React app and the production Flutter web bundle first.`,
    );
  }
}

await assertExists(reactDist, "React build output");
await assertExists(flutterDist, "Flutter web production output");

await rm(publicDir, { recursive: true, force: true });
await mkdir(publicDir, { recursive: true });

await cp(reactDist, publicDir, { recursive: true });
await mkdir(path.join(publicDir, "mobile"), { recursive: true });
await cp(flutterDist, path.join(publicDir, "mobile"), { recursive: true });

console.log("Prepared Vercel public directory: React at /, Flutter web at /mobile/");
