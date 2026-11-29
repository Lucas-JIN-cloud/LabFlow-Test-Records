# LabFlow Test Execution Report

| Item | Value |
| --- | --- |
| Executed | 2026-11-29, 13:25–15:20 (Asia/Shanghai) |
| Environment | Windows, Node.js **v24.21.0** (bundled runtime, not on PATH) |
| Target | LabFlow **1.4 (Dynamic LAN)** + mobile demo `LabFlow-Mobile-LoginFirst` |
| Executed by | Course team (automated on the local machine) |
| Result | **94 checks, 0 failures**; line coverage 72.18% |

## 1 Main system API end-to-end tests (node:test)

```powershell
node --test                        # normal environment
node --test --test-isolation=none  # when the sandbox forbids child processes
```

Result: **16 passed / 0 failed** (one parent test plus 15 subtests) in 352 ms.

| # | Subtest | What it covers |
| ---: | --- | --- |
| 1 | health and static frontend | `/api/health`, home page and `device.html` reachable, CSP header |
| 2 | network discovery exposes the current LAN configuration | `GET /api/net` returns host, port, address list and base URL |
| 3 | public device directory exposes effective status | Five public devices, soldering station in maintenance, `LF-` code format, lookup by code, unknown code 404 |
| 4 | device QR endpoint serves the booking deep link as SVG | `qr.svg` returns SVG containing `device.html?device=1`; unknown device 404 |
| 5 | authentication rejects bad credentials and protects private routes | Wrong password 401, private route without session 401, `/me` returns the display name |
| 6 | device list supports keyword, room, type and status filters | Four filter dimensions, summary counts 5/4/0/1 |
| 7 | reservation creation, conflict detection and approval | Create 201, overlap 409, availability query, teacher approval, notification |
| 8 | student can cancel a pending booking and the slot is released | Pending booking cancelled, slot free again |
| 9 | approved reservation cannot be cancelled inside the cutoff window | Cancel 10 minutes before start → 409 `CANCEL_WINDOW_CLOSED` |
| 10 | repair workflow stores photos, updates device state and notifies the student | Create repair, read photo, four photos 400, start→maintenance, complete→available, notification |
| 11 | equipment management enforces roles, snapshot updates and delete protection | Student create 403, teacher create, rename updates booking snapshot, delete in use 409, `deviceId` nulled after delete |
| 12 | administrator can manage users and the last admin is protected | Create user, new student reads another student's photo 403, demote last admin 409 `LAST_ADMIN` |
| 13 | teacher stats expose weekly utilization and peak hours | Seven-day series, peak-hour array |
| 14 | scheduler creates a 15-minute reservation reminder | Scan produces a `reservation_reminder` notification |
| 15 | notifications can be marked read and logout invalidates the session | Mark read, logout 204, session invalid 401 |

## 2 Coverage

`node --test --experimental-test-coverage`, overall: **lines 72.18% / branches 67.75% / functions 86.28%**.

| Module | Lines | Branches | Functions |
| --- | ---: | ---: | ---: |
| routes/net, routes/reservations, routes/stats, routes/users | 100.00% | 62.5–100% | 100% |
| routes/devices | 92.41% | 63.16% | 100% |
| services/stats, ids, router | 95–100% | 78–100% | 100% |
| services/devices | 91.20% | 66.00% | 94.74% |
| services/reservations | 88.30% | 48.53% | 100% |
| services/repairs | 75.86% | 37.93% | 77.78% |
| services/bookingRules | 71.88% | **25.00%** | 100% |
| http.js | 73.95% | 51.61% | 100% |
| static.js | 70.24% | 31.58% | 75.00% |
| scheduler.js | 61.70% | 50.00% | 50.00% |
| vendor/qrcode.cjs (bundled third party) | 57.12% | 88.07% | 73.42% |

> The bundled QR library is large and drags the total down; project modules mostly sit between 75% and 100%.

## 3 Mobile demo (LAN)

| Group | Script | Result |
| --- | --- | --- |
| Data layer | `labflow/tools/test-data-layer.js` | **11 / 11 passed** |
| UI and behaviour (real scripts in jsdom) | `labflow/tools/testenv/test-ui.js` | **41 / 41 passed** |
| Static routes | `curl` smoke (11 requests) | **11 / 11 as expected** |

Route smoke detail:

| Request | Result |
| --- | --- |
| `GET /login.html` `/student.html` `/teacher.html` `/data.js` | 200, correct MIME (1816 / 5388 / 7837 / 2605 B) |
| `GET /` | 302 → `/login.html` |
| `GET /api/health` `/api/version` | 200, `version 1.2.0` |
| `GET /nope.html` | 404 with a link back to login |
| `POST /login.html` | 405 (`Allow: GET, HEAD`) |
| `GET /download` | 200, APK download page |
| `GET /../server.js` | 404, no source disclosure |

## 4 UI automation (Selenium, 1.4)

Environment: Edge **158.0.4370.45** + pinned `msedgedriver` 158 + Python 3.13.2 + selenium 4.54.0, headless.

Result: **9 cases, all passed** in 9.1 s.

| # | Case | Result |
| ---: | --- | --- |
| 1 | Login page title, form, default role | passed |
| 2 | Student login redirect and name in the top bar | passed |
| 3 | Device list with five cards | passed |
| 4 | Search "示波" narrows to one card | passed |
| 5 | Device detail shows name and status | passed |
| 6 | Teacher overview: device total is 5 | passed |
| 7 | Review table has six headers | passed |
| 8 | No horizontal scroll at 390×844 | passed |
| 9 | Home page reachable | passed |

Note: case 7 failed twice on the first run, both times in the test code — `#bookingTable` is a `<tbody>`, not a `<table>`; and the section is hidden, so Selenium's `.text` is empty and `textContent` is required. After the fix everything passed; the product page was not changed.

## 5 Gaps (derived from coverage and the case set)

1. **Booking rule boundaries are barely tested.** `bookingRules` branch coverage is 25%: 30-minute alignment, the 08:00–22:00 window, the 0.5–4 hour duration and past times have no cases.
2. **HTTP pipeline error paths.** `http.js` branches at 51.6%: 413 body too large, 415 wrong type and Origin/CSRF checks are uncovered.
3. **Security.** Login rate limiting, reading another user's bookings and concurrent booking of the same slot are uncovered.
4. **Static serving.** `static.js` branches at 31.6%: directory traversal and cache headers are only partially exercised.
5. **Scheduler.** `scheduler.js` at 61.7%: only reminder creation is tested, not idempotency or failure handling.
6. **UI layer.** The main project has no browser automation; only the 10-31 manual acceptance record exists.

## 6 How to reproduce

```powershell
# Main system (repository root)
node --test
node --test --experimental-test-coverage

# Mobile demo
node labflow\tools\test-data-layer.js
node labflow\tools\testenv\test-ui.js

# Mobile service
cd labflow\LabFlow-Mobile-LoginFirst
node server.js
# open http://127.0.0.1:3000/login.html
```

## 7 Evidence

| File | Content |
| --- | --- |
| `logs/api-test-1.4.log` | Full output of the 16 passing tests |
| `logs/coverage-1.4.log` | Per-file coverage detail |
| `logs/mobile-tests.log` | 11 + 41 mobile checks |
| `logs/mobile-server-smoke.log` | Status codes for 11 routes |
| `selenium/report.json` | Selenium run: 9 total, 9 passed, 0 failed |
| `selenium/shots/*.png` | Nine UI screenshots |

> The sandbox forbids the Node test runner from spawning child processes, so the main suite ran in-process with `--test-isolation=none`; no test case or assertion was changed. On a normal machine `node --test` works as-is.
