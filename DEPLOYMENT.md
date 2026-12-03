# Deploying this version (Namecheap / cPanel)

This replaces the version currently running. Read it through once before starting.

## 0. Back up the current deployment first
1. cPanel → **Backup** (or phpMyAdmin → Export) — download the current database.
2. cPanel → File Manager — download/zip the current API folder and its `.env`, and the document storage folder (`LOCAL_STORAGE_PATH`).

## 0b. Build from the right code
Build and upload from the branch that contains this version (after it's merged into `main`, from `main`). Check before building:
```
git log --oneline -1          # must show this release's commit, not the previous one
```
A build from an older checkout looks fine but has none of the new screens (e.g. no **Scan** in Capture & Scan).

## 0c. HTTPS (do this before anything else)
Everything — the web app, the API and the scan bridge's allowed address — must be on `https://`.

1. **Certificates.** cPanel → **SSL/TLS Status** → tick both the app domain (e.g. `edms.yourdomain`) and the API domain/subdomain (e.g. `api.edms.yourdomain`) → **Run AutoSSL**. Wait until both show a valid certificate (green padlock when you open them).
2. **Force HTTPS on the web app.** Add the lines in `deploy/web-htaccess-additions.txt` to the site's **existing** `.htaccess`, *below* the `CLOUDLINUX PASSENGER CONFIGURATION` block (redirect to https, HSTS and security headers, no stale app after a deploy). **Never replace that `.htaccess`**: when the Node app and the web app share one site folder, the Passenger block in it is what sends `/api/...` to Node. Without it every API call gets the web server's own "404 Not Found" page and the app shows "Can't reach …". If it's lost: Setup Node.js App → STOP APP → START APP recreates it.
3. **Force HTTPS on the API.** cPanel → **Domains** → the API domain → turn on **Force HTTPS Redirect**. (The API's own `.htaccess` only blocks direct file access; Passenger serves the app.) The API also sends HSTS itself (`helmet` in `server.js`).
4. **API settings for HTTPS** in the API's `.env`:
   ```
   APP_URL=https://api.edms.yourdomain
   CLIENT_URL=https://edms.yourdomain       # the web app's origin, exactly — CORS allows only this
   TRUST_PROXY_HOPS=1                        # Passenger/Apache sits in front: needed for real client IPs and secure cookies
   GOOGLE_CALLBACK_URL=https://api.edms.yourdomain/api/auth/google/callback      # if social sign-in is used
   MICROSOFT_CALLBACK_URL=https://api.edms.yourdomain/api/auth/microsoft/callback
   ```
   Also add the https web app origin to the Google/Microsoft OAuth clients' allowed origins/redirects.
5. **Build the apps against the https API:** `--dart-define=API_BASE_URL=https://api.edms.yourdomain` (step 4). An `http://` API from an `https://` page is blocked by browsers as mixed content.
6. **Scan bridge.** On each scanning PC set `ALLOWED_ORIGINS=https://edms.yourdomain` in `local-agent/.env`. The bridge itself stays on `http://127.0.0.1:7820` — browsers treat the PC's own loopback address as secure, so an https page may call it (Chrome/Edge/Firefox; Safari is not supported for scanning).
7. **Check:** open `http://edms.yourdomain` → it must land on `https://`; open `https://api.edms.yourdomain/api/license/status` → JSON over https; sign in and confirm the browser console shows no "mixed content" or CORS errors.

## 1. Choose: upgrade the existing database, or start clean

### A. Upgrade (keep your data)
Run these against the existing database in phpMyAdmin (SQL tab), in order, skipping any already applied:
- `database/patches/2026-11-09_intake_destination_and_ocr.sql` — destination folder per agent key, OCR/scanning settings, and a backfill of the company on old audit entries (the Audit Trail is now filtered by company).

Or, from the cPanel Terminal in the API folder: `node scripts/migrate-intake-destination-and-ocr.js` (does the same, safe to re-run).

### B. Clean production database (no users, no records)
1. cPanel → **MySQL Databases**: create a database and a user; add the user to it with ALL PRIVILEGES.
2. phpMyAdmin → select the new database → **Import** `database/pspf_edms_production.sql`.
3. After step 3 below (API running), create the first administrator from the cPanel Terminal:
   ```
   cd ~/edms-api && source ~/nodevenv/edms-api/<node-version>/bin/activate
   node scripts/create-admin.js --email you@yourdomain --name "Your Name"
   ```
   It prints a one-time password. At first sign-in you set up an authenticator app (MFA). Run it again with the same email to reset a lost admin password.

## 2. Backend (API)
1. Upload the `backend/` folder to e.g. `~/edms-api` (do **not** upload `node_modules` or `.env`). The `backend/services/storage/` folder must be included — it is now in the repository.
2. cPanel → **Setup Node.js App** → your existing app (or Create): Application root `edms-api`, startup file `server.js`, Node 18+. Click **Run NPM Install**.
3. `.env` (keep your existing values; add/check these):
   ```
   DB_HOST=localhost
   DB_NAME=<cpaneluser_dbname>
   DB_USER=<cpaneluser_dbuser>
   DB_PASSWORD=...
   PLATFORM_PROVIDER_BASE_URL=https://<licensing platform>
   LOCAL_STORAGE_PATH=/home/<user>/edms-storage          # outside public_html
   WATCHED_INTAKE_ROOT=/home/<user>/edms-intake          # watched folder
   # optional: HTTPSMS_API_KEY=, HTTPSMS_FROM=+268...     # SMS via httpSMS
   # optional: NAPS2_CONSOLE_PATH=                         # server-side NAPS2 OCR (not available on shared hosting)
   ```
4. **Restart** the app. Check `https://<api-domain>/api/license/status` returns JSON.

## 3. Keep intake running (required on Namecheap)
Shared hosting puts the Node app to sleep when nobody is using the site, which stops the watched folder, FTP and email intake. Add a cron job so they run regardless:

cPanel → **Cron Jobs** → every 5 minutes:
```
cd /home/<user>/edms-api && /home/<user>/nodevenv/edms-api/<node-version>/bin/node scripts/run-intake.js >> logs/intake-cron.log 2>&1
```
It's safe alongside the running app (a database lock stops both checking at once).

### Watched folder on Namecheap
- Create the folder: File Manager → `/home/<user>/edms-intake`.
- Files reach it by: **Capture & Scan → Watched folder → Server folder → Add files** (from the browser); an FTP account whose directory is `edms-intake` (point scanners' "scan to FTP" there); or the local agent (`local-agent/`) from an office PC.
- In the app: **Integrations → Watched Folder**: choose the **destination folder**, tick Enabled, Save, Test connection.
- Waiting / captured / failed files, retry and delete are under **Capture & Scan → Watched folder → Server folder**.

## 4. Frontend (web app)
On your build machine:
```
cd frontend
flutter build web --release --dart-define=API_BASE_URL=https://<api-domain>
```
Upload the contents of `frontend/build/web/` to the site's document root, replacing the old app files — but **keep the existing `.htaccess`** (the build doesn't contain one). Windows desktop build: `flutter build windows --release --dart-define=API_BASE_URL=https://<api-domain>`.

## 5. After deploying — check
1. Sign in as the administrator; the dashboard loads.
2. **Settings → Record numbers**: generate record numbers for each document type (uploads fail without them).
3. **Repository**: create your folder plan. **Integrations**: storage, email (SMTP), SMS (Vonage or httpSMS), intake connectors.
4. Upload one file; open it in the viewer; search for it from the header (Ctrl+K).
5. Scanning: on each scanning PC install NAPS2 and run the scan bridge from `local-agent/` (see `local-agent/README.md`); set `ALLOWED_ORIGINS` to your app's address.

## What's new in this version
- Records, folders, audit, workflows, retention, sharing and capture are strictly separated per company; settings, integrations and backups are managed only by the company that runs the deployment.
- Insightful dashboard and reports (role-based), live header search.
- Capture & Scan: NAPS2 scanning, per-channel file browser (watched folder/FTP/email/scanner/uploads) with file operations; failed watched-folder files go to `failed/` for retry.
- Watched-folder destination per agent key; NAPS2 scan bridge; default OCR engine setting; SMS via Vonage or httpSMS.

## Rollback
Restore the backed-up API folder and `.env`, re-import the database backup, and restart the Node app.
