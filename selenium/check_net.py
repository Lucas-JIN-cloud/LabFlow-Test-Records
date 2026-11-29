# -*- coding: utf-8 -*-
"""LabFlow 部署冒烟：不依赖浏览器，只查 /api/health 和 /api/net。

用途：即使 Selenium 起不来，也能先证明"服务起来了、地址发现是对的"。
运行：python check_net.py
退出码：0 全通过；1 有失败。
"""
import json
import os
import sys
import urllib.error
import urllib.request

BASE = os.environ.get("LABFLOW_BASE", "http://127.0.0.1:3000").rstrip("/")
failures = 0
checks = 0


def check(name, cond, detail=""):
    global checks, failures
    checks += 1
    if cond:
        print(f"  PASS  {name}")
    else:
        failures += 1
        print(f"  FAIL  {name}  {detail}")


def get_json(path):
    with urllib.request.urlopen(f"{BASE}{path}", timeout=10) as response:
        return response.status, json.loads(response.read().decode("utf-8"))


def main():
    print(f"LabFlow 部署冒烟：{BASE}\n")

    try:
        status, health = get_json("/api/health")
        check("/api/health 返回 200", status == 200, f"status={status}")
        check("health.status == ok", health.get("status") == "ok", health)
    except Exception as exc:  # noqa: BLE001
        check("/api/health 可访问", False, repr(exc))
        print(f"\n{checks} 项检查，失败 {failures} 项")
        return 1

    try:
        status, net = get_json("/api/net")
        check("/api/net 返回 200", status == 200, f"status={status}")
        check("含 baseUrl", str(net.get("baseUrl", "")).startswith("http"), net.get("baseUrl"))
        check("含 addresses 列表", isinstance(net.get("addresses"), list))
        check("含 host / port", "host" in net and "port" in net)
        print(f"        baseUrl = {net.get('baseUrl')}")
        print(f"        host    = {net.get('host')}:{net.get('port')}")
        for item in net.get("addresses", []):
            print(f"        网卡     = {item.get('name')} {item.get('address')}")
    except urllib.error.HTTPError as exc:
        check("/api/net 可访问", False, f"HTTP {exc.code}")
    except Exception as exc:  # noqa: BLE001
        check("/api/net 可访问", False, repr(exc))

    print(f"\n{checks} 项检查，失败 {failures} 项")
    return 0 if failures == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
