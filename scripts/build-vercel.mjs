/**
 * Unified Vercel Build Script for VillageNova (v1.0.0-live)
 *
 * Produces `public/` containing:
 *   - `/`       -> VillageNova 3D Resident Web App (Flutter Web static export)
 *   - `/admin`  -> Next.js Supervisor Web Admin Portal (static export with basePath=/admin)
 * Paired with `api/index.py` (FastAPI Serverless Python) mounted at `/v1/*`.
 */

import { execSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const rootDir = path.resolve(__dirname, "..");
const publicDir = path.join(rootDir, "public");
const adminDir = path.join(rootDir, "apps", "admin");
const adminOutDir = path.join(adminDir, "out");
const residentDistCommitted = path.join(rootDir, "deploy", "web-resident");
const residentDistLocal = path.join(rootDir, "apps", "mobile", "build", "web");

function run(cmd, cwd, extraEnv = {}) {
  console.log(`\n> [${path.relative(rootDir, cwd) || "."}] ${cmd}`);
  execSync(cmd, {
    cwd,
    stdio: "inherit",
    env: { ...process.env, ...extraEnv },
  });
}

// 1. Clean output directory
fs.rmSync(publicDir, { recursive: true, force: true });
fs.mkdirSync(publicDir, { recursive: true });

// 2. Copy VillageNova 3D Resident Web App to `public/`
const residentSrc = fs.existsSync(path.join(residentDistCommitted, "index.html"))
  ? residentDistCommitted
  : residentDistLocal;

if (!fs.existsSync(path.join(residentSrc, "index.html"))) {
  throw new Error(
    "Missing Flutter Web bundle! Expected deploy/web-resident/index.html or apps/mobile/build/web/index.html.",
  );
}
console.log(`Copying VillageNova Resident Web App from ${path.relative(rootDir, residentSrc)} -> public/`);
fs.cpSync(residentSrc, publicDir, { recursive: true });

// 3. Build Next.js Supervisor Web Admin Portal as static export under `/admin`
if (!fs.existsSync(path.join(adminDir, "node_modules"))) {
  run("npm ci --no-audit --no-fund", adminDir);
}
fs.rmSync(adminOutDir, { recursive: true, force: true });
run("npm run build", adminDir, { VERCEL_UNIFIED_BUILD: "1" });

if (!fs.existsSync(path.join(adminOutDir, "index.html"))) {
  throw new Error("Next.js Admin static export failed: apps/admin/out/index.html not found.");
}

// 4. Mount Admin Portal at `public/admin/`
const publicAdminDir = path.join(publicDir, "admin");
fs.cpSync(adminOutDir, publicAdminDir, { recursive: true });

console.log("\n✓ Unified Vercel build complete:");
console.log("  - Resident App:     /");
console.log("  - Supervisor Admin: /admin");
console.log("  - FastAPI Backend:  /v1/* (api/index.py)");
