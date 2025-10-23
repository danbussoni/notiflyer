<p align="center">
  <img src="./logo.png" alt="Notiflyer Logo" width="120"/>
</p>

# 🎧 Notiflyer — Webradio / Streaming 'NOW PLAYING' CONTENT to Windows 10/11 Notification Bar

![Version](https://img.shields.io/badge/version-1.0.0-blue)
![License](https://img.shields.io/badge/License-Apache%202.0-blue.svg)
![GitHub stars](https://img.shields.io/github/stars/danbussoni/Notiflyer?style=social)
![GitHub forks](https://img.shields.io/github/forks/danbussoni/Notiflyer?style=social)
![GitHub issues](https://img.shields.io/github/issues/danbussoni/Notiflyer)
![GitHub last commit](https://img.shields.io/github/last-commit/danbussoni/Notiflyer)

**Notiflyer** brings your web-based music or video players into the Windows notification area.  
It connects a simple browser bookmarklet to a lightweight PowerShell daemon that reacts to title changes — turning “Now Playing” updates from any Chromium-based browser into native Windows notifications.  

---

## 🚀 Overview

Notiflyer uses two local components working together:

1. **Bookmarklet (Browser Side)**  
   A tiny JavaScript snippet observes the current media title or page element using `MutationObserver`.  
   Each time the title changes, it writes the update to disk as `results.txt` by generating a download from a `Blob`.  
   The browser overwrites the same file every time (using the helper extension below).

2. **PowerShell Daemon (System Side)**  
   The daemon script (`windows_notification_daemon.ps1`) runs locally and watches for changes to `results.txt`.  
   When a change is detected, it creates a new Windows notification, appends an entry to a log,  
   and maintains a **single tray icon** that represents all notifications.

Together, they form a simple bridge between your web player and the Windows notification system — completely offline, no APIs or servers involved.

---

## 🧠 Concept

- **Input:** Browser bookmarklet → saves `"Now Playing"` text to `results.txt`.  
- **Watcher:** PowerShell daemon → monitors file changes (`FileSystemWatcher`).  
- **Output:** Native Windows balloon notifications + Action Center history + persistent log.  

This allows any supported player site (YouTube, TuneIn, Spotify Web, BitChute, generic webradios, etc.) to display track info directly in your Windows notification bar.

---

## 📂 Repository Structure

```tree
/ (repo root)
├─ README.md
├─ main/                               # files to be placed in the same download folder from browser
│  ├─ windows_notification_daemon.ps1  # daemon
│  ├─ start_notiflyer.bat              # starts daemon
│  ├─ windows_notification_daemon.lock # [dummy repo file] created locally from daemon execution (lockfile)
│  ├─ results.txt                      # [dummy repo file] created locally by the bookmarklet and/or the pipeline: stage data
│  ├─ NotifyIconContents.txt           # [dummy repo file] created locally by the bookmarklet and/or the pipeline: last shown content
│  └─ NotifyIconContentsLog.txt        # [dummy repo file] created locally by the bookmarklet and/or the pipeline: history log
├─ requirements/
│  ├─ bookmarklets/
│  │  ├─ bookmarklet_youtube.js
│  │  ├─ bookmarklet_bitchute.js
│  │  ├─ bookmarklet_radiogeneric.js
│  │  ├─ bookmarklet_tunein.js
│  │  └─ bookmarklet_spotifyweb.js
└─ .gitignore
```
---

## ⚙️ Requirements

- Windows **10 or 11**
- A **Chromium-based browser** (Chrome, Edge, Brave, etc.)
- **Downloads Overwrite Existing Files** extension → required so that the bookmarklet always overwrites `results.txt`  
  🔗 [Extension GitHub page](https://github.com/zach-adams/downloads-overwrite-already-existing-files)
- Disable the browser option:  
  **“Ask where to save each file before downloading”**
- The scripts and the browser’s **default download folder must be the same directory**
- You must check the site configuration to allow automatic downloads as well
- For browsers such as Brave, where it has its own protection mechanism for blocking popups and trackers, it can interfere with the MutationObserver ingestion behavior, so disabling this for the target tab as well
---

## 💡 How It Works

### 🧩 The Bookmarklet
- Observes the target element (usually a player title or `document.title`) via `MutationObserver`
- When the element changes, creates a text `Blob` and triggers a download named `results.txt`
- The file is saved/overwritten in the same folder as the PowerShell script
- Prints debug information to the **browser console** for monitoring
- ⚠️ Some websites block `blob:` downloads due to **CSP (Content Security Policy)** — check console errors if it fails

### ⚙️ The Daemon (`windows_notification_daemon.ps1`)
- Uses `FileSystemWatcher` to instantly detect when `results.txt` changes
- Keeps a **single persistent tray icon**
- Displays a Windows balloon tip with the updated title
- Appends each unique title to:
  - `NotifyIconContents.txt` → latest title  
  - `NotifyIconContentsLog.txt` → full timestamped log
- Maintains a lockfile (`windows_notification_daemon.lock`) to prevent multiple instances
- Automatically removes the lock on exit or Ctrl+C

### ▶️ Starting the Daemon
Run `start_notiflyer.bat` — it opens a visible, optionally elevated PowerShell window with:
- Execution policy bypass
- `-NoExit` to show logs and status messages
- Automatic start of `windows_notification_daemon.ps1`

---

## 📖 Usage

1. Place all files in the same directory as your browser’s **Downloads** folder  
2. Install the **Downloads Overwrite** extension  
3. Disable the “Ask where to save each file before downloading” option  
4. Add the bookmarklet(s) from `requirements/bookmarklets/` to your bookmarks bar (just create a bookmark with the js content provided)
5. Open any supported site (YouTube, TuneIn, Spotify Web, BitChute, etc.)  
6. Run `start_notiflyer.bat` → a PowerShell window will open and stay visible  
7. Click your bookmarklet → it will save/update `results.txt`  
8. The daemon detects the change and displays a Windows notification 🎶  

Each new track or title change adds another notification in the Windows Action Center —  
but only one tray icon stays visible at all times 🪶

---

## ❓ FAQ

**Q: Can I make my own bookmarklet?**  
👉 Yes! Open DevTools → Inspect the element that displays the current track →  
Replace the CSS selector in any of the sample bookmarklets and minify it into a one-line version.

**Q: Some sites don’t work! Why?**  
🔐 Sites with strict CSP may block `Blob` or programmatic downloads.  
Check the console for `"Refused to load blob:"` or related messages — that means it’s blocked by site policy.

**Q: Why do scripts need to stay in the same folder as downloads?**  
📁 Because the bookmarklet performs a standard download — it must land exactly where the daemon is watching.

**Q: Will it spam duplicate notifications?**  
🧩 No. The daemon compares titles; identical ones are ignored. Only *unique* updates trigger new notifications.

**Q: How do I stop it safely?**  
✋ Close the PowerShell window or press **Ctrl+C** — this will remove the lockfile and stop the watcher gracefully.

### FAQ: Expected Behavior of the Lockfile

**Q1: What happens when I close the PowerShell window normally using Ctrl+C and `exit`?**  
👉: The daemon terminates gracefully and the lockfile (`windows_notification_daemon.lock`) is automatically deleted from disk. This ensures that a new instance can start without any leftover lockfile.

**Q2: What happens if I close the PowerShell window forcefully using the "X" button?**  
👉: In this case, the lockfile may remain on disk, creating an "orphaned lockfile."  
- This is **not a problem**.  
- The next time you run the pipeline, the script will detect or overwrite the existing lockfile, writing the new PID to the same file name.  
- There is **no risk** of conflicts or errors from leaving an orphaned lockfile.  

**Q3: Can I safely delete the lockfile after a forced exit?**  
👉: Yes, it is safe to delete the lockfile manually if you wish, but it is not necessary. The pipeline will automatically handle it on the next execution.

**Summary:**  
- Normal exit (Ctrl+C and `exit`) → lockfile removed.  
- Forced exit (window "X") → lockfile may remain, but the pipeline will safely overwrite it next run.  
- There is no risk associated with orphaned lockfiles.

---

## ⚠️ Troubleshooting

| Issue | Cause | Solution |
|-------|--------|-----------|
| No notification | `results.txt` not updated | Ensure browser downloads into same folder |
| Blob blocked | CSP restriction | Check console, site may not support `blob:` |
| Multiple tray icons | Duplicate daemons | Stop all PowerShell instances, restart with `.bat` |
| Log duplicates | Repeated identical titles | Verify the site actually changes the player text |
| First Notification only works | If W11, Focus Assist | Check the Focus Assist restriction policy; it may be too restrictive. Adjust it for PowerShell at the top. |

---

## 🔒 Privacy & Security

- No external APIs, servers, or network access are used  
- Everything runs locally (browser + PowerShell)  
- The browser extension only overwrites filenames — review its code if desired  
- Bookmarklets only observe visible text or title fields — no user data is sent anywhere

---

## 🧰 Advanced Notes

You can further customize the notification title, icon, or message duration inside `windows_notification_daemon.ps1`.  
The tray icon is persistent during the session and keeps the Action Center history of your playback.

---

## 🪪 License
Apache License 2.0

Copyright (c) 2025 Danilo Bussoni
Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.

---

✨ **Notiflyer** — Bringing your web streams to life in the Windows notification bar.  
Offline, simple, and beautifully minimal.
