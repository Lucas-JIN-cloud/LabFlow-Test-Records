# -*- coding: utf-8 -*-
"""
LabFlow 界面自动化测试（Selenium 4 + 无头 Edge）

运行前提：LabFlow 服务已在 http://127.0.0.1:3000 启动（node src/server.js）。
单独运行：
    python test_labflow_ui.py
或由 run-selenium.ps1 自动起服务、装依赖、跑完收尾。
"""
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path

from selenium import webdriver
from selenium.webdriver.common.by import By
from selenium.webdriver.edge.service import Service
from selenium.webdriver.support import expected_conditions as EC
from selenium.webdriver.support.ui import Select, WebDriverWait

BASE = os.environ.get("LABFLOW_BASE", "http://127.0.0.1:3000").rstrip("/")
HERE = Path(__file__).resolve().parent
SHOTS = HERE / "shots"
SHOTS.mkdir(exist_ok=True)
LOCAL_DRIVER = HERE / "driver" / "msedgedriver.exe"

DEVICE_TOTAL = 5


def make_driver():
    options = webdriver.EdgeOptions()
    if os.environ.get("LABFLOW_HEADLESS", "1") != "0":
        options.add_argument("--headless=new")
    options.add_argument("--window-size=1280,900")
    options.add_argument("--disable-gpu")
    options.add_argument("--no-sandbox")
    options.add_argument("--disable-dev-shm-usage")
    options.add_argument("--disable-software-rasterizer")
    options.add_argument("--disable-features=RendererCodeIntegrity,Translate")
    options.add_argument("--no-first-run")
    options.add_argument("--disable-extensions")
    options.add_argument("--remote-allow-origins=*")
    run_tmp = HERE / ".tmp"
    run_tmp.mkdir(exist_ok=True)
    profile_dir = tempfile.mkdtemp(prefix="edge-profile-", dir=str(run_tmp))
    options.add_argument(f"--user-data-dir={profile_dir}")
    for edge_binary in (
        r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
        r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
    ):
        if os.path.exists(edge_binary):
            options.binary_location = edge_binary
            break
    options.page_load_timeout = 30
    if LOCAL_DRIVER.exists():
        print(f"使用本地驱动：{LOCAL_DRIVER}")
        driver = webdriver.Edge(service=Service(executable_path=str(LOCAL_DRIVER)), options=options)
    else:
        print("未找到本地驱动，交给 Selenium Manager 自动匹配")
        driver = webdriver.Edge(options=options)
    print(f"浏览器就绪：Edge {driver.capabilities.get('browserVersion', '?')}")
    return driver


class LabFlowUITest(unittest.TestCase):
    driver = None
    wait = None

    @classmethod
    def setUpClass(cls):
        try:
            cls.driver = make_driver()
            cls.wait = WebDriverWait(cls.driver, 20)
        except Exception:
            import traceback

            trace = traceback.format_exc()
            (HERE / "driver-error.txt").write_text(trace, encoding="utf-8")
            print(trace, file=sys.stderr)
            raise

    @classmethod
    def tearDownClass(cls):
        if cls.driver:
            cls.driver.quit()

    # ---------- 工具方法 ----------

    def shot(self, name):
        path = SHOTS / f"{name}.png"
        try:
            self.driver.save_screenshot(str(path))
        except Exception:
            pass
        return path.name

    def login(self, role):
        driver = self.driver
        driver.get(f"{BASE}/login.html")
        Select(driver.find_element(By.ID, "role")).select_by_value(role)
        # 选择身份后 login.js 会自动填入演示账号
        self.wait.until(lambda d: d.find_element(By.ID, "username").get_attribute("value"))
        driver.find_element(By.ID, "loginButton").click()
        page = "student.html" if role == "student" else "teacher.html"
        self.wait.until(lambda d: page in d.current_url)

    def device_cards(self):
        return self.driver.find_elements(By.CSS_SELECTOR, "#deviceList .device-card")

    # ---------- 用例 ----------

    def test_01_login_page_renders(self):
        """登录页可打开，标题与表单存在"""
        self.driver.get(f"{BASE}/login.html")
        self.assertIn("LabFlow", self.driver.title)
        self.assertTrue(self.driver.find_element(By.ID, "loginForm").is_displayed())
        self.assertEqual(
            Select(self.driver.find_element(By.ID, "role")).first_selected_option.get_attribute("value"),
            "student",
        )
        self.shot("01-login")

    def test_02_student_login(self):
        """学生登录后进入学生工作台，顶栏显示姓名"""
        self.login("student")
        name = self.wait.until(
            lambda d: d.find_element(By.ID, "studentName").text.strip() or None
        )
        self.assertTrue(name)
        self.shot("02-student-workbench")

    def test_03_device_list(self):
        """设备列表加载出 5 台种子设备"""
        self.login("student")
        self.wait.until(EC.presence_of_element_located((By.CSS_SELECTOR, "#deviceList .device-card")))
        self.assertEqual(len(self.device_cards()), DEVICE_TOTAL)
        self.shot("03-device-list")

    def test_04_search_filter(self):
        """搜索“示波”后只剩 1 张卡片"""
        self.login("student")
        self.wait.until(EC.presence_of_element_located((By.CSS_SELECTOR, "#deviceList .device-card")))
        box = self.driver.find_element(By.ID, "searchInput")
        box.clear()
        box.send_keys("示波")
        self.wait.until(lambda d: len(d.find_elements(By.CSS_SELECTOR, "#deviceList .device-card")) == 1)
        self.assertIn("示波", self.device_cards()[0].text)
        self.shot("04-search")

    def test_05_device_detail(self):
        """点击卡片进入详情，显示设备名与状态"""
        self.login("student")
        self.wait.until(EC.presence_of_element_located((By.CSS_SELECTOR, "#deviceList .device-card")))
        self.device_cards()[0].find_element(By.TAG_NAME, "button").click()
        title = self.wait.until(
            lambda d: d.find_element(By.ID, "detailName").text.strip() or None
        )
        self.assertTrue(title)
        self.assertNotEqual(self.driver.find_element(By.ID, "detailStatus").text.strip(), "")
        self.shot("05-device-detail")

    def test_06_teacher_overview(self):
        """教师登录后总览的设备总数为 5"""
        self.login("teacher")
        total = self.wait.until(
            lambda d: d.find_element(By.ID, "totalDevices").text.strip() or None
        )
        self.assertEqual(total, str(DEVICE_TOTAL))
        self.shot("06-teacher-overview")

    def test_07_booking_table(self):
        """预约审核表存在且为 6 列表头"""
        self.login("teacher")
        # #bookingTable 是 tbody，表头在同属一个 table 的 thead 里
        tbody = self.wait.until(EC.presence_of_element_located((By.ID, "bookingTable")))
        table = tbody.find_element(By.XPATH, "./ancestor::table[1]")
        headers = table.find_elements(By.CSS_SELECTOR, "thead th")
        # 该 section 默认隐藏，WebElement.text 对不可见元素返回空串，必须读 textContent
        labels = [h.get_attribute("textContent").strip() for h in headers]
        self.assertEqual(len(labels), 6, labels)
        self.assertEqual(labels[0], "学生")
        try:
            nav = self.driver.find_element(By.CSS_SELECTOR, "#teacherNav button[data-section='bookings']")
            nav.click()
            self.wait.until(EC.visibility_of_element_located((By.ID, "bookingTable")))
        except Exception:
            pass
        self.shot("07-teacher-bookings")

    def test_08_mobile_viewport(self):
        """390×844 视口下登录页无横向滚动（CDP 模拟，避免 resize 触发 tab 崩溃）"""
        cdp = self.driver.execute_cdp_cmd
        cdp(
            "Emulation.setDeviceMetricsOverride",
            {"width": 390, "height": 844, "deviceScaleFactor": 2, "mobile": True},
        )
        try:
            self.driver.get(f"{BASE}/login.html")
            self.wait.until(EC.presence_of_element_located((By.ID, "loginForm")))
            overflow = self.driver.execute_script(
                "return document.documentElement.scrollWidth - window.innerWidth;"
            )
            self.assertLessEqual(overflow, 1, f"横向溢出 {overflow}px")
            self.shot("08-mobile-login")
        finally:
            cdp("Emulation.clearDeviceMetricsOverride", {})

    def test_09_home_page(self):
        """首页可访问"""
        self.driver.get(f"{BASE}/")
        self.wait.until(lambda d: "LabFlow" in d.title or "福大" in d.title)
        self.shot("09-home")


RESULT_FILE = HERE / "report.json"


def main():
    (HERE / "driver-error.txt").unlink(missing_ok=True)
    try:
        suite = unittest.defaultTestLoader.loadTestsFromTestCase(LabFlowUITest)
        result = unittest.TextTestRunner(verbosity=2).run(suite)
    except Exception as exc:  # 启动浏览器就失败时，也要留下痕迹
        RESULT_FILE.write_text(
            json.dumps({"base_url": BASE, "error": f"{type(exc).__name__}: {exc}"}, ensure_ascii=False, indent=2),
            encoding="utf-8",
        )
        raise

    summary = {
        "base_url": BASE,
        "total": result.testsRun,
        "passed": max(0, result.testsRun - len(result.failures) - len(result.errors)),
        "failed": len(result.failures),
        "errors": len(result.errors),
        "failure_names": [case.id().rsplit(".", 1)[-1] for case, _ in result.failures],
        "error_names": [case.id().rsplit(".", 1)[-1] for case, _ in result.errors],
        "screenshots": sorted(p.name for p in SHOTS.glob("*.png")),
    }
    if (HERE / "driver-error.txt").exists():
        summary["driver_error"] = (HERE / "driver-error.txt").read_text(encoding="utf-8")[:4000]
    RESULT_FILE.write_text(json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"\n结果已写入 {RESULT_FILE}")
    return 0 if result.wasSuccessful() else 1


if __name__ == "__main__":
    raise SystemExit(main())
