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

## Starting them: `start.bat`

Double-click **`start.bat`**. One window opens and runs whichever tools
are switched on in `.env`:

```
RUN_AGENT=true          # watched-folder agent
RUN_SCAN_BRIDGE=true    # scan bridge
```

Set either to `false` to leave it off. To run just one without editing
`.env`, double-click **`start-agent.bat`** or **`start-scan-bridge.bat`**
(from a command line: `node start.js --agent` / `node start.js --bridge`).

Both keep running until you **close the window or press Ctrl+C**. If one
stops unexpectedly it is restarted after 10 seconds. Output from both is
shown in the window, prefixed `[agent ]` or `[bridge]`.

**Start at sign-in:** press Win+R, type `shell:startup`, and put a
shortcut to `start.bat` in the folder that opens. (Set the shortcut's
*Run* to *Minimized* to keep the window out of the way.)

---

## Watched folder (`agent.js`)

Watches a folder on **this machine** and uploads whatever lands in it,
using the same intake pipeline as Capture & Scan's bulk upload
(auto-classification, duplicate detection, workflow auto-routing).
It runs continuously: a new file is usually uploaded within a few seconds,
and the folder is re-checked every `POLL_SECONDS` (default 10) as a
fallback. A file is only picked up once it has stopped changing for 5
seconds, so a scanner still writing a multi-page PDF isn't uploaded
half-finished. Temporary files (`~$…`, `.tmp`, `.part`) are ignored.

### Setup

1. In the app: **Administration / Integrations → Local agent keys →
   Generate key**. Give it a name and choose the **destination folder** —
   the Repository folder this agent's files are filed into. Copy the key;
   it's shown only once. (The destination can be changed later on the same
   screen without touching this PC.)
2. Copy this `local-agent` folder to the PC, copy `.env.example` to `.env`
   and fill in `API_BASE_URL`, `API_KEY` and `WATCH_FOLDER`.
3. Double-click `start-agent.bat` (or `start.bat`). It should say
   "Watching <folder>". Drop a file in the folder: it is uploaded and
   moved into `processed/`; files that fail to upload move into `failed/`.

Prefer Task Scheduler over a window that stays open? `node agent.js --once`
(or `run.ps1`) does a single pass and exits — schedule that on a repeating
trigger instead. Don't run both at once.

### Where files go

First match wins: `FOLDER_ID` in `.env` (an override — normally leave
blank) → the destination set on the key → the **Watched Folder**
integration's destination folder → `CAPTURE_DEFAULT_FOLDER_ID` on the
server. If none is set, the upload is refused and **files stay in the
watched folder** until a destination is chosen.

### Notes

- A file that fails to upload (network error) is moved to `failed/` and
  left for a person to look at — not retried automatically. A setup
  problem (revoked key, no destination) leaves files where they are, and
  the agent tries again every minute until it's fixed.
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
4. Double-click `start-scan-bridge.bat` (or `start.bat`), then open
   http://127.0.0.1:7820/status — it should show `"naps2Installed": true`.
5. To start it at sign-in, use the `shell:startup` shortcut described under
   **Starting them** above. Or, without a window, Task Scheduler:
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
