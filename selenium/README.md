# LabFlow 界面自动化测试（Selenium）

> 测试目标：**1.3 版**（`test-evidence\LabFlow-1.3`，含局域网部署改动：`HOST` 默认 `0.0.0.0`、启动横幅、`GET /api/net`）。
> 换成别的目录：`-AppPath <路径>`。

## 为什么选 Selenium

课程要求使用自动化测试工具，项目是 Web 系统，机器上已有 Edge，Selenium 是最直接的选择：驱动由 Selenium Manager 按浏览器版本自动匹配，不用手工下 driver；用例写成 Python `unittest`，跑完直接得到“通过/失败/截图”三样东西，截图能直接贴进博客。

对比过但没选：Appium（需要真机或模拟器，本项目没有）、Katalon Studio（低代码 IDE，脚本评审和 diff 不友好）、TestComplete（商业授权）。

## 三条命令

```powershell
cd labflow\selenium

# 1. 装依赖（只装到本目录 libs，不动系统环境）
python -m pip install -r requirements.txt --target libs -i https://mirrors.cloud.tencent.com/pypi/simple

# 2. 跑（自动在 3100 端口起服务、跑完自动停）
powershell -ExecutionPolicy Bypass -File .\run-selenium.ps1
```

脚本默认用 **3100** 端口，不占用开发时的 3000，避免复用到旧版服务。
端口被残留进程占用时会提示；加 `-KillStale` 可自动结束它。

## 驱动（已内置，不用下载）

`driver/msedgedriver.exe` 已经放好，版本 **158.0.4370.45**，和本机 Edge 完全一致（25 MB）。用例会优先用它，找不到才交给 Selenium Manager 自动下载。

Edge 自动升级后如果提示版本不匹配，执行一次：

```powershell
powershell -ExecutionPolicy Bypass -File .\download-driver.ps1
```

脚本会读本机 Edge 版本 → 下载对应驱动 → 解压到 `driver/` → 打印版本号。

> 建议把 `driver/` 加进 `.gitignore`，25 MB 的二进制不适合进课程仓库；队友第一次跑时用上面的脚本补一次即可。

## 产出

| 文件 | 内容 |
| --- | --- |
| `report.json` | 总数 / 通过 / 失败 / 失败用例名 / 截图清单（浏览器起不来时含 `driver_error`） |
| `shots/01-login.png` … `09-home.png` | 每条用例的界面截图 |
| `smoke.log` | `/api/health`、`/api/net` 部署冒烟结果（不依赖浏览器） |
| `run.stdout.log` / `run.stderr.log` | 完整输出，失败时看这里 |
| `driver-error.txt` | 浏览器启动失败时的完整 traceback |
| 控制台输出 | `unittest` 的逐条结果，可直接截图 |

## 用例（9 条）

| # | 用例 | 断言 |
| ---: | --- | --- |
| 1 | 登录页可打开 | 标题含 LabFlow；表单可见；默认身份=student |
| 2 | 学生登录 | 跳转 `student.html`；顶栏显示姓名 |
| 3 | 设备列表 | `.device-card` 数量 = 5 |
| 4 | 搜索过滤 | 输入“示波”后只剩 1 张，且含“示波” |
| 5 | 设备详情 | 详情页设备名非空、状态非空 |
| 6 | 教师总览 | `#totalDevices` = 5 |
| 7 | 预约审核表 | 表头 6 列 |
| 8 | 移动端视口 | 390×844 下无横向滚动（`scrollWidth - innerWidth ≤ 1`） |
| 9 | 首页 | 标题含 LabFlow / 福大 |

## 常见问题

**驱动下载失败**：Selenium Manager 会从微软站点取 `msedgedriver`，公司网络或代理可能拦截。把 `SE_CACHE_PATH` 指到一个可写目录，或手动下载对应版本驱动并设置 `webdriver.edge.service.Service(executable_path=...)`。

**Edge 版本不匹配**：驱动按 Edge 版本自动匹配，一般不用管；Edge 自动升级后首次运行会重新下载。

**找不到 Python**：脚本会依次找 `python` 命令、`LABFLOW_PYTHON` 环境变量、DeepSeek Harness 自带运行时。都没有就装一个 Python 3.10+。

**端口 3000 被占**：先关掉已开的 LabFlow 服务，或用 `-Base http://127.0.0.1:3001` 并手动改服务端口。

**无头模式看不到界面**：这是故意的，CI 和截图都用无头；要肉眼看就把 `test_labflow_ui.py` 里 `--headless=new` 去掉。
