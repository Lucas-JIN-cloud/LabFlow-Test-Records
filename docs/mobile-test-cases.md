# LabFlow Mobile Demo — Test Case Catalogue

| Item | Value |
| --- | --- |
| Document version | v1.0 (design; execution results are recorded in section 7) |
| Build under test | LabFlow 1.2 LAN demo (APK 1.2.0 / server.js 1.2.0) |
| Components | `LabFlow_1.2_LoginFirst_APK_Build`, `LabFlow-Mobile-LoginFirst` |
| Date | 2026-11-29 |
| Cases | 95 (P0 28 / P1 42 / P2 25) |
| Related | `verification-report.md`, project README |

## 1 Scope

**In scope:** login and session, device browsing and search, booking submission and conflicts, my bookings and cancellation, repair submission, teacher overview and review, repair workflow, device management, error handling and security, mobile layout.

**Out of scope and why:**

| Item | Reason |
| --- | --- |
| Real-device installation | No Android device or emulator on the test machine |
| Public internet access | Designed for LAN; the APK used to pin an IP at build time |
| Data sharing across devices | Data lives in each device's `localStorage`; the architecture does not support it |
| Main system API tests | Different target; see `test/api.test.js` in the main repository |

## 2 Environment and fixtures

| Item | Value |
| --- | --- |
| Server | Node.js ≥ 18; `node server.js`, listening on `0.0.0.0:3000` |
| Entry point | `http://127.0.0.1:3000/login.html` (`/` redirects with 302) |
| Viewport | 390×844, DPR 2 (DevTools device emulation) |
| Accounts | `student` / `Student@2026`; `teacher` / `Teacher@2026` (any non-empty pair works in the prototype) |
| Seed data | Five devices: 1 oscilloscope A201, 2 DC power supply A201, 3 soldering station B102 (maintenance), 4 signal generator A203, 5 multimeter B105 |
| Reset | Delete `labflow_db_v1` from Local Storage and `labflowUser` / `labflowRole` from Session Storage, then reload |
| Time options | Start: 08/09/10/11/13/14/15/16; end: 09/10/11/12/14/15/16/17 (fixed dropdowns) |

## 3 IDs, priorities and verdicts

- ID format `MODULE-nn`: LG login/session, SD device browsing, BK booking, MC my bookings, RP repair, TV teacher review, TR repair flow, DV device management, EX errors/security.
- **P0** main loop (blocking for a demo), **P1** business rules and permissions, **P2** boundaries, copy and UX.
- Verdicts: pass / fail / blocked / not run; every failure links to a defect ID.
- Severity: critical (blocks the main loop or corrupts data), major (wrong rule but a workaround exists), minor (copy, styling, UX).

## 4 Cases

### 4.1 Login and session (LG)

| ID | P | Precondition | Steps | Expected |
| --- | --- | --- | --- | --- |
| LG-01 | P0 | Storage cleared | Open `/login.html`, role Student, `student` / `Student@2026`, submit | Redirects to `student.html`; name shown in top bar and greeting; five devices listed |
| LG-02 | P0 | Storage cleared | Role Teacher, `teacher` / `Teacher@2026` | Redirects to `teacher.html`; overview cards show 5 / 0 / 0 / 0; five device rows |
| LG-03 | P1 | Storage cleared | Empty username, any password | Alert "请输入用户名和密码！"; stays on login; no `labflowUser` in session storage |
| LG-04 | P1 | Storage cleared | Username `student`, empty password | Same as LG-03 |
| LG-05 | P2 | Storage cleared | Username three spaces, valid password | Trimmed to empty, blocked as LG-03 |
| LG-06 | P0 | Logged out | Open `/student.html` directly | Redirected to `index.html` (login page); student page does not render |
| LG-07 | P0 | Logged out | Open `/teacher.html` directly | Same as LG-06 |
| LG-08 | P1 | Student logged in | Click "退出登录" in the sidebar | Session storage cleared; back to login; browser Back still bounces to login |
| LG-09 | P1 | Student logged in | Press F5 | Still on the student page; bookings and repairs survive |
| LG-10 | P1 | Student logged in | Close and reopen the app/tab | Back to login (session storage cleared) |
| LG-11 | P1 | Student logged in | Console: `sessionStorage.setItem('labflowRole','teacher')`, open `teacher.html` | Teacher UI opens — client-side role guard is bypassable (recorded as DEF-02) |

### 4.2 Device browsing and search (SD)

| ID | P | Precondition | Steps | Expected |
| --- | --- | --- | --- | --- |
| SD-01 | P0 | Student logged in, seed data | Open the device list | Five cards matching the seed; device 3 shows maintenance, the other four available |
| SD-02 | P0 | As above | Search "示波" | Only the oscilloscope |
| SD-03 | P1 | As above | Search "b1" | Soldering station (B102) and multimeter (B105); case-insensitive |
| SD-04 | P2 | As above | Search "xyz" | Empty state "没有找到相关设备，试试其他关键词。" |
| SD-05 | P2 | As above | Search " 示波 " with spaces | Same as SD-02 |
| SD-06 | P0 | As above | Click "查看详情" | Detail shows name, room, description, status; date defaults to today, start 08:00, end 09:00 |
| SD-07 | P1 | An approved booking is in progress | Open the device list | That device reads "已预约"; after the booking ends it returns to "空闲" |
| SD-08 | P1 | Seed data | Open device 3 and submit a booking | Alert "设备维修中，暂不可预约！"; no booking created |
| SD-09 | P2 | Student logged in | Open `student.html?device=4`, then `?device=99` | First opens device 4; second stays on the list |
| SD-10 | P2 | Student logged in | Click "▦ 扫码查询" and enter 3 / 99 / cancel | 3 opens the soldering station; 99 alerts "未找到该设备！"; cancel does nothing |

### 4.3 Booking submission (BK)

| ID | P | Precondition | Steps | Expected |
| --- | --- | --- | --- | --- |
| BK-01 | P0 | Seed data, student logged in | Device 1, tomorrow, 09:00–10:00, submit | Alert "预约申请已提交，等待教师审核。"; jumps to my bookings with a pending record; survives reload |
| BK-02 | P0 | Pending booking 09:00–10:00 exists | Submit 09:30–10:30 for the same device and date | Alert "预约时间冲突，请重新选择！"; count unchanged |
| BK-03 | P1 | 09:00–10:00 exists | Submit 10:00–11:00 | Accepted (back-to-back is not an overlap) |
| BK-04 | P1 | Any device | Submit 10:00–10:00, then 11:00–10:00 | Slot hint "请选择正确的开始和结束时间。"; submit alert "请选择有效的预约日期和时间！" |
| BK-05 | P0 | Remove the date input's `min` in DevTools | Choose yesterday and submit | Blocked with "请选择有效的预约日期和时间！" |
| BK-06 | P0 | Current time is past the slot | Submit today 08:00–09:00 | Blocked with "不能预约已经过去的时段！" |
| BK-07 | P1 | As BK-06 | Read the slot hint before submitting | Hint should say the slot has passed; it says "该时间段目前可以申请预约。" — hint and validation disagree (DEF-01) |
| BK-08 | P1 | Seed data | Submit a booking from device 3's detail page | Blocked with "设备维修中，暂不可预约！" |
| BK-09 | P1 | A cancelled record exists for the slot | Submit again | Accepted (cancelled records do not block) |
| BK-10 | P1 | A rejected record exists for the slot | Submit again | Accepted (rejected records do not block) |
| BK-11 | P2 | Seed data | Submit 08:00–09:00 and 16:00–17:00 | Both accepted; date and time stored correctly |
| BK-12 | P2 | Device detail not opened | Call `submitBooking()` from the console | No record created; alert says "设备维修中，暂不可预约！" even though no device was selected (minor copy issue) |
| BK-13 | P1 | An approved booking is in progress | Submit a slot overlapping the current time | Blocked: approved records participate in conflict detection |
| BK-14 | P2 | Seed data | Double-click submit quickly | Only one record is created |

### 4.4 My bookings and cancellation (MC)

| ID | P | Precondition | Steps | Expected |
| --- | --- | --- | --- | --- |
| MC-01 | P0 | Student A has two bookings | Open my bookings | Only records whose student is A |
| MC-02 | P1 | No bookings | Open my bookings | "暂无预约记录。" |
| MC-03 | P0 | A pending record | Cancel and confirm | Status becomes "已取消"; button disappears; alert "预约已取消！" |
| MC-04 | P1 | After MC-03 | Book the same slot again | Accepted (cancellation releases the slot) |
| MC-05 | P1 | An approved booking, start time in the future | Cancel | Allowed; status becomes "已取消" |
| MC-06 | P0 | An approved booking, start time reached | Cancel | Blocked with "该预约已开始使用，无法取消！" |
| MC-07 | P2 | A pending record | Cancel, then dismiss the confirm dialog | Status unchanged; button still present |
| MC-08 | P2 | Cancelled or rejected record | Inspect the card | No cancel button |
| MC-09 | P1 | Student A logged in, a booking of student B exists | Console: `cancelBooking('<B's id>')` | Returns early on the student mismatch; B's record unchanged |

### 4.5 Repair submission (RP)

| ID | P | Precondition | Steps | Expected |
| --- | --- | --- | --- | --- |
| RP-01 | P0 | Device 4 detail | Description "屏幕不亮", no photo, submit | Alert "报修申请已提交！"; jumps to my repairs with a pending record; survives reload |
| RP-02 | P0 | As above | Submit with an empty description | Blocked with "请填写故障描述！" |
| RP-03 | P0 | As above | Attach a 3 MB image | Blocked with "请选择小于 2MB 的图片！" |
| RP-04 | P1 | As above, `accept` removed in DevTools | Attach a .txt file | Rejected as a non-image with the same alert |
| RP-05 | P0 | As above | Attach a 500 KB JPEG | Accepted; the repair card shows the photo |
| RP-06 | P2 | As above | Submit three repairs with 1.5 MB images | From the third, alert "浏览器存储空间不足，请使用更小的图片。"; no partial record |
| RP-07 | P2 | A repair exists, switch to teacher | Teacher repairs page | The repair is visible (same-origin `localStorage`) |
| RP-08 | P2 | Students A and B each have repairs | Log in as each | Each sees only their own |
| RP-09 | P2 | A repair with a photo | Reload | Record and photo persist |

### 4.6 Teacher overview and review (TV)

| ID | P | Precondition | Steps | Expected |
| --- | --- | --- | --- | --- |
| TV-01 | P0 | Seed data | Teacher overview | Devices 5, pending 0, pending repairs 0, approved 0; three empty chart rows; five device rows |
| TV-02 | P1 | Two pending bookings and one pending repair | Open the overview | Notice "当前有 2 项预约待审核、1 项报修待处理，请及时跟进。"; sidebar badge shows 2 |
| TV-03 | P0 | One pending booking | Approve | Status "已通过"; action column becomes "已处理"; student sees it after reload |
| TV-04 | P0 | One pending booking | Reject | Status "已拒绝"; the student can no longer cancel it |
| TV-05 | P1 | A processed record | Inspect the action column | "已处理", no approve/reject buttons |
| TV-06 | P1 | Device is under maintenance | Approve its pending booking | Blocked with "该设备维修中，不能批准预约！" |
| TV-07 | P1 | An approved 09:00–10:00 exists | Approve a pending 09:30–10:30 | Blocked with "与其他已批准预约冲突！" |
| TV-08 | P1 | Two pending bookings for the same slot | Approve the first, then the second | First succeeds; second is blocked by the conflict check |
| TV-09 | P2 | An approved record | Call `reviewBooking(id,'approved')` again | Returns early; no duplicate state change |
| TV-10 | P2 | No bookings | Open the review page | Table shows "暂无预约申请" |
| TV-11 | P1 | Student submits on phone A, teacher logs in on phone B | Check the review list | The booking is absent — no cross-device data (recorded, not counted as a failure) |

### 4.7 Repair workflow (TR)

| ID | P | Precondition | Steps | Expected |
| --- | --- | --- | --- | --- |
| TR-01 | P0 | A pending repair | Click "开始维修" | Repair becomes "处理中"; the device becomes "维修中" and cannot be booked |
| TR-02 | P0 | After TR-01 | Click "维修完成" | Repair becomes "已完成"; device returns to "空闲" when no other repair is in flight |
| TR-03 | P1 | Two repairs for one device, one processing and one pending | Complete the processing one | Device becomes "空闲" (the code only checks `processing`) even though a pending repair remains — recorded as DEF-09 |
| TR-04 | P1 | A pending repair | Console: `updateRepair('<id>','completed')` | Illegal transition blocked; stays "待处理" |
| TR-05 | P2 | A processing repair | Inspect the buttons | Only "维修完成" is shown |
| TR-06 | P2 | No repairs | Open the repair page | "暂无报修记录" |
| TR-07 | P1 | A completed repair | Student's my-repairs page | Status shows "已完成" |

### 4.8 Device management (DV)

| ID | P | Precondition | Steps | Expected |
| --- | --- | --- | --- | --- |
| DV-01 | P0 | Teacher device page | Add a device with name, room and description | List grows by one (id 6), status available; form clears and collapses; alert "设备已添加！" |
| DV-02 | P1 | As above | Save with only the name | Blocked with "请完整填写设备名称、实验室和描述！" |
| DV-03 | P1 | As above | Name `<img src=x onerror=alert(1)>` | Rendered as text; no dialog, no image request (escaping works) |
| DV-04 | P0 | Device 1 exists | Click "设为维修" | Status "维修中"; the device cannot be booked |
| DV-05 | P1 | Device 1 has an approved booking in progress | Click "设为空闲" | The list still shows "已预约" (effective status wins) while the stored status is available — display and storage disagree (DEF-03) |
| DV-06 | P0 | Device 4 has no linked records | Delete and confirm | Removed; the student list loses one device after reload |
| DV-07 | P0 | Device 1 has a pending booking | Delete | Blocked with "该设备存在未完结的预约或报修，暂不能删除！" |
| DV-08 | P1 | A device has a processing repair | Delete | Blocked as in DV-07 |
| DV-09 | P2 | Any removable device | Delete, then dismiss the confirm dialog | Not deleted |
| DV-10 | P1 | A deleted device had bookings | View the historical booking as a student | Still shows the original device name (snapshot); no page error |

### 4.9 Errors, security and compatibility (EX)

| ID | P | Precondition | Steps | Expected |
| --- | --- | --- | --- | --- |
| EX-01 | P0 | Machine WLAN IP is 10.198.136.107 | Install the APK built for 10.205.28.144 and open it | Cannot load (address mismatch) — a distribution blocker; rebuild for the current IP |
| EX-02 | P1 | Server not running | Open the APK or port 3000 | Load failure; no custom error page (improvement) |
| EX-03 | P1 | — | `localStorage.setItem('labflow_db_v1','not-json')`, open the student page | Alert "数据读取异常，请检查浏览器存储。"; script stops and lists stay empty |
| EX-04 | P2 | Any state | Clear localStorage and reload | Seed data is rebuilt with no bookings or repairs |
| EX-05 | P1 | Teacher page | Add a device whose description is `<script>alert(1)</script>` | Rendered as text; script does not run |
| EX-06 | P2 | Teacher page | Add a 1000-character description, view on 390×844 | Cards wrap; no horizontal scroll, no overlap |
| EX-07 | P1 | 390×844 | Open login, three student pages, four teacher pages | No horizontal scrollbar; buttons reachable |
| EX-08 | P2 | 844×390 landscape | Student detail and teacher table | Usable layout; table scrolls horizontally; no overlap |
| EX-09 | P2 | Two teacher tabs | Change a device status in tab A | Tab B refreshes via the `storage` event |
| EX-10 | P1 | Server running | Request `/nope.html` | 404 page with a link back to login |
| EX-11 | P1 | Server running, an APK exists in `output/` | Open `/download` and click the button | Page shows file name and size; the download returns an APK with `application/vnd.android.package-archive` |
| EX-12 | P1 | Server running | `curl -X POST http://127.0.0.1:3000/login.html` | 405 with `Allow: GET, HEAD` |
| EX-13 | P2 | Server running | `curl --path-as-is http://127.0.0.1:3000/../server.js` | 403 or 404; no source disclosure |
| EX-14 | P2 | Student page open while the teacher approves | Switch back without reloading | Still "待审核"; the student page does not listen to `storage` (DEF-06) |

## 5 Coverage matrix

| Feature | Cases | Method |
| --- | --- | --- |
| Login, role, session | LG-01–11 | Manual + console |
| Device list, search, effective status | SD-01–10 | Manual |
| Booking, conflict, time validation | BK-01–14 | Manual + console |
| My bookings, cancellation rules | MC-01–09 | Manual |
| Repair submission, photo checks, quota | RP-01–09 | Manual |
| Review (approve, reject, conflict, maintenance) | TV-01–11 | Manual |
| Repair state machine, device linkage | TR-01–07 | Manual |
| Device CRUD and delete protection | DV-01–10 | Manual |
| Security (privilege escalation, XSS, traversal) | LG-11, MC-09, EX-05, EX-13 | Manual + curl |
| Storage errors, compatibility, layout | EX-03–09 | Manual |
| Server routes | EX-10–13 | curl |

## 6 Case counts

| Module | Cases | P0 | P1 | P2 |
| --- | ---: | ---: | ---: | ---: |
| LG login and session | 11 | 4 | 6 | 1 |
| SD device browsing | 10 | 3 | 3 | 4 |
| BK booking | 14 | 4 | 7 | 3 |
| MC my bookings | 9 | 3 | 4 | 2 |
| RP repair | 9 | 4 | 1 | 4 |
| TV review | 11 | 3 | 6 | 2 |
| TR repair flow | 7 | 2 | 3 | 2 |
| DV device management | 10 | 4 | 5 | 1 |
| EX errors and security | 14 | 1 | 7 | 6 |
| **Total** | **95** | **28** | **42** | **25** |

## 7 Execution log (fill in when running)

| Case | Executor | Time | Result | Evidence | Defect |
| --- | --- | --- | --- | --- | --- |
|  |  |  |  |  |  |

## 8 Defects found by review

| ID | Case | Symptom | Severity | Status | Note |
| --- | --- | --- | --- | --- | --- |
| DEF-01 | BK-07 | Slot hint ignores past times; says available but submission is blocked | Minor | Confirmed, not fixed | `renderSlots()` in `student.js` |
| DEF-02 | LG-11 | No authentication; the role lives in session storage and can be tampered with | Critical | Design limitation | Prototype; real auth needed in Beta |
| DEF-03 | DV-05 | "Set to available" overrides an in-progress approved booking | Minor | To fix | `setDeviceStatus()` in `teacher.js` |
| DEF-04 | — | The guide says "tap the avatar to log out"; the button is in the sidebar | Trivial | Docs mismatch | Sync docs or UI |
| DEF-05 | RP-06 | A 2 MB photo becomes ~2.7 MB in base64 against a ~5 MB quota | Minor | To assess | Store compressed images or use IndexedDB |
| DEF-06 | EX-14 | The student page does not refresh after a review | Trivial | To fix | Add a `storage` listener |
| DEF-07 | BK-11 | No 12:00 start or 13:00 end option; the dropdown is inconsistent | Trivial | Suggested | Gaps in 08:00–17:00 |
| DEF-08 | EX-01 | The original bundle lacked a backend, had no `login.html`, and pinned an old IP | Critical | Fixed in the workspace build | Rebuild for the current IP |
| DEF-09 | TR-03 | Completing one repair frees a device that still has a pending repair | Minor | To confirm | `updateRepair()` only checks `processing` |

## 9 How to use this catalogue

1. Run the P0 cases first (28); only then move to P1/P2.
2. Screenshot every failure and export `localStorage` as evidence.
3. This table covers the mobile demo only; the main system has its own API suite (`node:test`).
