# LabFlow Test Records

Testing evidence for **LabFlow**, a campus lab equipment booking platform, produced by team LabRunners during the Alpha sprint (2026-11-21 to 11-28). Target build: **1.4 (Dynamic LAN)**.

## Results at a glance

| Layer | Result |
| --- | --- |
| API end-to-end (`node:test`) | **16/16 passed**, 352 ms, 91 assertions |
| Code coverage | lines **72.18%** / branches 67.75% / functions 86.28% |
| Mobile data layer + UI (jsdom) | **52/52 passed** (11 + 41) |
| Deployment smoke (`/api/health`, `/api/net`) | **6/6 passed** |
| UI automation (Selenium + headless Edge) | **9/9 passed**, 9.1 s |
| APK packaging checks | 450 entries, `zipalign` passed, v2 signature valid |

**94 checks in total, 0 failures.**

## Documents

| Document | Description |
| --- | --- |
| [Testing post](docs/testing-post.md) | Test planning, tool selection and usage, case documentation, lessons learned, quality assessment |
| [Test execution report](docs/test-execution-report.md) | Full record of this run, per-file coverage, gaps |
| [Mobile test cases](docs/mobile-test-cases.md) | 95 cases for the mobile demo (P0 28 / P1 42 / P2 25) |

## Raw logs

| Log | Content |
| --- | --- |
| [api-test-1.4.log](logs/api-test-1.4.log) | Full output of the 16 API tests |
| [coverage-1.4.log](logs/coverage-1.4.log) | Per-file line / branch / function coverage |
| [mobile-tests.log](logs/mobile-tests.log) | 11 + 41 mobile checks |
| [mobile-server-smoke.log](logs/mobile-server-smoke.log) | Status codes for 11 static routes |

## UI automation

`selenium/` holds nine Selenium 4 cases against headless Edge, covering the login page, student login redirect, device list, search filter, device detail, teacher overview, review table, the 390×844 viewport and the home page.

```powershell
cd selenium
python -m pip install -r requirements.txt --target libs -i https://mirrors.cloud.tencent.com/pypi/simple
powershell -ExecutionPolicy Bypass -File .\run-selenium.ps1
```

The script starts LabFlow on port 3100, runs the deployment smoke first, then the nine cases, and writes `report.json` plus nine screenshots.

| Artifact | Description |
| --- | --- |
| [selenium/report.json](selenium/report.json) | `total 9 / passed 9 / failed 0` |
| `selenium/shots/*.png` | Login, workbench, device list, search, detail, teacher overview, review table, mobile viewport, home |

> `selenium/driver/` (25 MB) and `selenium/libs/` are not committed. `run-selenium.ps1` fetches what it needs for the local Edge version; `download-driver.ps1` does the driver part manually.

## Reproduce

```powershell
# API tests (in the LabFlow repository root)
node --test
node --test --experimental-test-coverage

# Mobile demo
node labflow\tools\test-data-layer.js
node labflow\tools\testenv\test-ui.js

# Deployment smoke (server running)
python selenium\check_net.py
```

## Notes

- Every test run uses a temporary directory and a temporary database, so the development database is never touched.
- The mobile client is a Capacitor-wrapped LAN demo; its UI checks execute the real scripts in jsdom, without rendering styles.
- This is coursework: devices, rooms and accounts are sample data.
