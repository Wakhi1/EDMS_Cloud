# Local agent: watched folder + scanner bridge

Two small tools that run on a PC in the office, for things the remotely
deployed EDMS can't do by itself:

- **`agent.js` — watched folder.** Uploads files dropped into a folder on
  this PC (e.g. a scanner's "scan to folder" location).
- **`scan-bridge.js` — scan from inside the EDMS.** Lets users scan from a
  scanner or multifunction printer attached to this PC straight from the
  app (Smart Upload → **Scan**), using [NAPS2](https://www.naps2.com) — with
  NAPS2's OCR when that's the chosen OCR engine.

Both need only Node.js 18 or later — no npm install.

---

## Watched folder (`agent.js`)

Scans a folder on **this machine** and uploads whatever it finds, using
the same intake pipeline as Capture & Scan's bulk upload
(auto-classification, duplicate detection, workflow auto-routing).
Single-shot — one run scans once and exits — so it runs on a schedule.

### Setup

1. In the app: **Administration / Integrations → Local agent keys →
   Generate key**. Give it a name and choose the **destination folder** —
   the Repository folder this agent's files are filed into. Copy the key;
   it's shown only once. (The destination can be changed later on the same
   screen without touching this PC.)
2. Copy this `local-agent` folder to the PC, copy `.env.example` to `.env`
   and fill in `API_BASE_URL`, `API_KEY` and `WATCH_FOLDER`.
3. Test once by hand: `node agent.js` — it should report "No new files" or
   a successful upload. Uploaded files move into `processed/`; files that
   fail to upload move into `failed/`.
4. Register it in Task Scheduler on a repeating trigger:
   - Action → Start a program, Program/script: `powershell.exe`
   - Arguments: `-NoProfile -ExecutionPolicy Bypass -File "<full path to>\run.ps1"`
   - Trigger: repeat every 5 minutes (or what suits your volume), indefinitely

### Where files go

First match wins: `FOLDER_ID` in `.env` (an override — normally leave
blank) → the destination set on the key → the **Watched Folder**
integration's destination folder → `CAPTURE_DEFAULT_FOLDER_ID` on the
server. If none is set, the upload is refused and **files stay in the
watched folder** until a destination is chosen.

### Notes

- A file that fails to upload (network error) is moved to `failed/` and
  left for a person to look at — not retried automatically. A setup
  problem (revoked key, no destination) leaves files where they are.
- Revoking the key in Integrations immediately stops this agent; generate
  a new one and update `.env` to resume.

---

## Scanner bridge (`scan-bridge.js`)

A browser can't talk to a scanner, so this listens on `127.0.0.1` and runs
NAPS2's command line (`NAPS2.Console.exe`) when someone clicks **Scan** in
the app. The scanned pages come back to the app as one PDF, which is then
uploaded through the normal upload flow under the user's own sign-in — the
bridge never sees EDMS credentials.

### Setup (on each PC with a scanner)

1. Install NAPS2 7 or later from https://www.naps2.com (default location
   `C:\Program Files\NAPS2`). Open it once and check the scanner works.
2. If the OCR engine in the app is **NAPS2** (Settings → OCR & scanning),
   install the OCR language(s), e.g. English:
   `"C:\Program Files\NAPS2\NAPS2.Console.exe" --install ocr-eng`
3. In `.env` set `ALLOWED_ORIGINS` to the address you open the EDMS at,
   e.g. `https://edms.example.gov` (comma-separate several). Only those
   pages (and localhost) can use this PC's scanner.
4. Test: `node scan-bridge.js`, then open http://127.0.0.1:7820/status — it
   should show `"naps2Installed": true`.
5. Start it automatically at sign-in with Task Scheduler:
   - Trigger: **At log on** (of this user)
   - Action → Start a program, Program/script: `powershell.exe`
   - Arguments: `-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "<full path to>\run-scan-bridge.ps1"`
   - Tick **Run only when user is logged on** — scanner drivers need the
     user's desktop session, so it can't run as a background service.

### Notes

- Drivers: **WIA** suits most USB/network scanners on Windows; use
  **TWAIN** if the scanner's own driver only offers that; **eSCL** finds
  AirScan-capable network printers without any driver.
- One scan at a time per PC. A scan that hasn't finished after 10 minutes
  is stopped.
- If the bridge uses a different port, set `BRIDGE_PORT` here and the same
  address in the app (Settings → OCR & scanning → Scan bridge address).
