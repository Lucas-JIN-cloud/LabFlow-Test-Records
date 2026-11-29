# LabFlow UI Automation (Selenium)

> Target: **LabFlow 1.4 (Dynamic LAN)**. Point the runner at another checkout with `-AppPath <path>`.

## Why Selenium

The course requires a testing tool, the project is a web application, and Edge is already installed. Selenium's driver is matched to the browser version automatically by Selenium Manager, so nothing has to be downloaded by hand. Cases are written with Python `unittest`, which gives a pass/fail line per case plus screenshots that can go straight into the report.

Rejected alternatives: Appium (needs a real device or emulator; neither is available), Katalon Studio (low-code IDE, projects diff badly), TestComplete (commercial, desktop-oriented).

## Three commands

```powershell
cd selenium

# 1. dependencies (into this folder only, nothing global)
python -m pip install -r requirements.txt --target libs -i https://mirrors.cloud.tencent.com/pypi/simple

# 2. run (starts LabFlow on port 3100, stops it afterwards)
powershell -ExecutionPolicy Bypass -File .\run-selenium.ps1
```

The runner uses port **3100** so it never collides with the development server on 3000. If the port is occupied by a leftover process, the script says so; add `-KillStale` to end it automatically.

## Driver

`driver/msedgedriver.exe` is pinned at **158.0.4370.45**, matching the local Edge (25 MB). The suite prefers the local file and only falls back to Selenium Manager when it is missing.

After an Edge auto-update the driver no longer matches; run:

```powershell
powershell -ExecutionPolicy Bypass -File .\download-driver.ps1
```

It reads the local Edge version, downloads the matching driver, unpacks it into `driver/` and prints the version.

> Add `driver/` and `libs/` to `.gitignore`; 66 MB of binaries does not belong in a course repository.

## Output

| File | Content |
| --- | --- |
| `report.json` | total / passed / failed, failing case names, screenshot list (includes `driver_error` if the browser never started) |
| `shots/01-login.png` … `09-home.png` | One screenshot per case |
| `smoke.log` | `/api/health` and `/api/net` deployment smoke, no browser needed |
| `run.stdout.log` / `run.stderr.log` | Full output; check here when something fails |
| `driver-error.txt` | Full traceback when the browser fails to start |

## Cases (9)

| # | Case | Assertion |
| ---: | --- | --- |
| 1 | Login page opens | Title contains LabFlow; form visible; default role is student |
| 2 | Student login | Redirects to `student.html`; name in the top bar |
| 3 | Device list | Five device cards |
| 4 | Search filter | Typing "示波" leaves exactly one card |
| 5 | Device detail | Name and status are non-empty |
| 6 | Teacher overview | Device total is 5 |
| 7 | Review table | Six column headers |
| 8 | Mobile viewport | No horizontal scroll at 390×844 |
| 9 | Home page | Reachable, title correct |

## Troubleshooting

**Driver download fails.** Selenium Manager fetches `msedgedriver` from Microsoft; corporate or campus networks often block it. Use the pinned driver or point `SE_CACHE_PATH` at a writable folder.

**`tab crashed`.** Headless Edge can crash in restricted environments. The suite already avoids `set_window_size` at startup and passes `--no-sandbox` and friends; if it still crashes, run with `-Headed` to use a visible window.

**Python not found.** The runner looks for `python` on PATH, then `LABFLOW_PYTHON`, then a bundled runtime. Install Python 3.10+ if none is found. The Microsoft Store `python.exe` stub does not work.

**Port 3000 or 3100 busy.** The runner fails with the PID; stop it or pass `-KillStale`.
