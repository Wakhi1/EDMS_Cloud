# MTN EDMS — setup guide (mtn.edms.docsecuresd.com)

Server: cPanel user `docsyrgv`, site/app folder `/home/docsyrgv/mtn.edms.docsecuresd.com`,
API in `edms_api/`, Node.js 24, clean database. Do the parts in order.

---

## Part 1 — First sign-in (10 min)

1. Open **https://mtn.edms.docsecuresd.com**. The **license activation** screen appears (new database) → enter your MTN license key → **Activate**.
2. Sign in: **admin@test.com** + the password from `database\mtn_edms_clean.ADMIN-PASSWORD.txt`.
3. Set up the **authenticator app** when asked (Microsoft/Google Authenticator: scan the QR code, enter the 6-digit code). Save the backup codes it shows.
4. Change the password: top-right menu → **Settings → Profile**. Then delete the `ADMIN-PASSWORD.txt` file from your PC.
5. Optional: **Users & Groups** → change the admin's email from admin@test.com to a real one, or create named admin accounts and deactivate admin@test.com.

## Part 2 — Prepare the system for documents (15 min)
Nothing can be captured until these exist.

1. **Departments** → add MTN's departments.
2. **Retention & Disposal** → add MTN's **document types** (e.g. Contract, Invoice, HR Record) and **retention classes**. (One type, *General / Unclassified*, already exists — anything unrecognised is filed under it.)
3. **Settings → Record numbers** → for **every** document type (including *General / Unclassified*) click **Generate** (e.g. 500). Each document filed uses one number; **uploads fail with "No available record index" without them.**
4. **Repository** → **New folder** → create the folder plan (e.g. `Inbox`, `Finance`, `HR`). Create one called **`Inbox`** (or `Scanned`) now — the FTP intake files into it.

## Part 3 — Keep automatic intake running (5 min, required)
cPanel puts the Node app to sleep when the site is idle, which stops FTP/folder intake. A cron job keeps it running.

cPanel → **Cron Jobs** → *Add New Cron Job* → **Common Settings: Once Per Five Minutes** → Command:
```
cd /home/docsyrgv/mtn.edms.docsecuresd.com/edms_api && /home/docsyrgv/nodevenv/mtn.edms.docsecuresd.com/24/bin/node scripts/run-intake.js >> /home/docsyrgv/edms-intake-cron.log 2>&1
```
(If cPanel's Node page shows a different `nodevenv/...` path, use that one, ending in `/bin/node`.)
Check it after 5 minutes: File Manager → `/home/docsyrgv/edms-intake-cron.log` should have lines like `run-intake: ftp — No new files`.

## Part 4 — Capture from your FTP account

Find your FTP account's details: cPanel → **FTP Accounts** → your account → **Configure FTP Client**. Note the **username** (looks like `scans@docsecuresd.com`), **server** (`ftp.docsecuresd.com`), **port 21**, and the account's **directory** (shown in the account list, e.g. `/home/docsyrgv/mtn.edms.docsecuresd.com/edms_api/watched-intake`).

> The directory must be somewhere the web can't reach: **inside `edms_api`** (its `.htaccess` blocks web access) or outside the site folder entirely — never directly in the site folder or `public_html`. MTN's account uses `edms_api/watched-intake`, which is correct.

Choose **one** of these:

### Option A — Recommended: the server reads the FTP folder directly
Fastest and simplest (no FTP login needed by the app, since the FTP folder is on the same server).

1. File Manager → `/home/docsyrgv/mtn.edms.docsecuresd.com/edms_api/.env` → Edit → add (use your account's directory):
   ```
   WATCHED_INTAKE_ROOT=/home/docsyrgv/mtn.edms.docsecuresd.com/edms_api/watched-intake
   ```
   Save. **Setup Node.js App → RESTART**.
2. App → **Integrations → Watched Folder**:
   - *Pick up files from*: leave **blank**
   - *Poll interval (seconds)*: `60`
   - *Destination folder*: **Inbox**
   - tick **Enabled** → **Save changes** → **Test connection** (should say *Watching /home/docsyrgv/mtn.edms.docsecuresd.com/edms_api/watched-intake*).
3. Point scanners/people at the FTP account (scanner "Scan to FTP": server `ftp.docsecuresd.com`, port 21, the FTP username and password, folder `/`).
4. Files arrive → within 5 minutes they're in the Repository under **Inbox**. Watch it in **Capture & Scan → Watched folder** (Captured files / Server folder). The app creates `processed/` and `failed/` subfolders in the FTP folder — that's normal.

### Option B — The app logs in to the FTP account
Use this if the FTP account is on another server.

App → **Integrations → FTP Intake**:
- *Host*: `ftp.docsecuresd.com` · *Port*: `21`
- *Username*: the full FTP username (with `@docsecuresd.com`) · *Password*: the FTP password
- *Remote path*: `/`
- *Poll interval (minutes)*: `5`
- *Destination folder*: **Inbox**
- tick **Use FTPS (explicit TLS)**; if the test shows a certificate error, also tick **Accept the server's own certificate**
- tick **Enabled** → **Save changes** → **Test connection**.
Captured files are moved to `processed/` on the FTP server. Watch it in **Capture & Scan → FTP intake**.

**Don't enable both A and B on the same FTP folder.**

## Part 5 — Test it end to end (5 min)
1. Upload a test PDF with FileZilla (or File Manager) into the FTP folder.
2. Capture & Scan → your channel → **Check now** (or wait up to 5 minutes).
3. It shows under **Captured files** with a record number; click it → the document opens.
   - *Failed — No available record index*: generate record numbers (Part 2, step 3).
   - *Nothing happens*: the channel card says *No destination* / *Off* → fix in Integrations.

## Part 6 — Email, SMS and scanning (when needed)
- **Email (notifications, password resets):** cPanel → Email Accounts → create `no-reply@docsecuresd.com` → app **Integrations → E-mail & notifications**: host `mail.docsecuresd.com`, port `465`, tick TLS/SSL, the full address + password, From `MTN EDMS <no-reply@docsecuresd.com>`, Enabled → Test connection.
- **SMS codes:** Integrations → SMS Gateway → Vonage or httpSMS (the guide on that screen lists the steps).
- **Scanning from a desk scanner inside the app:** on each scanning PC install NAPS2 (naps2.com), copy the `local-agent` folder, set `ALLOWED_ORIGINS=https://mtn.edms.docsecuresd.com` in its `.env`, start `run-scan-bridge.ps1` (see `local-agent\README.md` for starting it at Windows sign-in). Then **Capture & Scan → Scan**.

## If something breaks
| Symptom | Fix |
|---|---|
| App says *Can't reach https://mtn.edms.docsecuresd.com*, `/api/license/status` shows a LiteSpeed 404 | The site `.htaccess` lost its Passenger block → Setup Node.js App → STOP APP → START APP |
| Intake stops overnight | Cron job missing/wrong — check `/home/docsyrgv/edms-intake-cron.log` |
| Upload/capture: *No available record index* | Settings → Record numbers → Generate for that type |
| Locked out of admin | cPanel Terminal: `source ~/nodevenv/mtn.edms.docsecuresd.com/24/bin/activate && cd ~/mtn.edms.docsecuresd.com/edms_api && node scripts/create-admin.js --email you@docsecuresd.com --name "Your Name"` (prints a new one-time password) |
