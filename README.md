# LabFlow 测试记录

LabRunners 团队在 Alpha 冲刺（2026-11-21 至 11-28）期间对 LabFlow 校园实验室设备预约平台的测试记录。被测版本 **1.4（Dynamic LAN）**。

## 结果速览

| 层 | 结果 |
| --- | --- |
| 接口端到端（`node:test`） | **16/16 通过**，352 ms，91 条断言 |
| 代码覆盖率 | 行 **72.18%** / 分支 67.75% / 函数 86.28% |
| 移动端数据层 + 界面（jsdom） | **52/52** 通过（11 + 41） |
| 部署冒烟（`/api/health`、`/api/net`） | **6/6** 通过 |
| 界面自动化（Selenium + 无头 Edge） | **9/9 通过**，9.1 s |
| APK 打包校验 | 450 条目、`zipalign` 通过、v2 签名有效 |

合计 **94 项检查，0 失败**。

## 文档

| 文档 | 说明 |
| --- | --- |
| [测试篇（中文终稿）](docs/测试篇-终稿.md) | 测试工作安排、工具选型与应用、用例文档、测试经验、项目测试评价 |
| [Testing Post (English)](docs/Testing-Post-EN.md) | 与中文版对应的英文版本 |
| [测试执行报告](docs/测试执行报告-2026-11-29.md) | 本次执行的完整记录与覆盖率明细 |
| [手机端测试用例表](docs/测试用例-手机端.md) | 95 条用例（P0 28 / P1 42 / P2 25） |

## 原始日志

| 日志 | 内容 |
| --- | --- |
| [api-test-1.4.log](logs/api-test-1.4.log) | 16 项接口测试的完整输出 |
| [coverage-1.4.log](logs/coverage-1.4.log) | 逐文件行 / 分支 / 函数覆盖率 |
| [mobile-tests.log](logs/mobile-tests.log) | 手机端 11 + 41 项检查 |
| [mobile-server-smoke.log](logs/mobile-server-smoke.log) | 11 条静态路由冒烟 |

## 界面自动化

`selenium/` 下是用 Selenium 4 + 无头 Edge 写的 9 条界面用例，覆盖登录页、学生登录跳转、设备列表、搜索过滤、设备详情、教师总览、预约审核表、390×844 视口、首页。

```powershell
cd selenium
python -m pip install -r requirements.txt --target libs -i https://mirrors.cloud.tencent.com/pypi/simple
powershell -ExecutionPolicy Bypass -File .\run-selenium.ps1
```

脚本会自动在 3100 端口拉起 LabFlow 服务、先跑部署冒烟、再跑 9 条用例，输出 `report.json` 与 9 张截图。

| 产物 | 说明 |
| --- | --- |
| [selenium/report.json](selenium/report.json) | `total 9 / passed 9 / failed 0` |
| `selenium/shots/*.png` | 9 张界面截图（登录、工作台、设备列表、搜索、详情、教师总览、审核表、移动端、首页） |

> `selenium/driver/`（驱动，25 MB）与 `selenium/libs/`（依赖）没有入库，`run-selenium.ps1` 会按本机 Edge 版本自动补齐；也可先运行 `download-driver.ps1`。

## 复现

```powershell
# 接口测试（在 LabFlow 仓库根目录）
node --test
node --test --experimental-test-coverage

# 手机端
node labflow\tools\test-data-layer.js
node labflow\tools\testenv\test-ui.js

# 部署冒烟（服务已启动时）
python selenium\check_net.py
```

## 说明

- 测试数据全部使用临时目录与临时数据库，不污染开发库；
- 移动端为 Capacitor 套壳的局域网演示版，界面用例用 jsdom 执行真实脚本，不渲染样式；
- 本项目为课程作业，设备与房间均为示例数据。
