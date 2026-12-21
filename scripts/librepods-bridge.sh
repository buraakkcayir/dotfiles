#!/usr/bin/env bash
set -euo pipefail
exec python3 - "$@" <<'PYEOF'
import json
import os
import re
import subprocess
import sys

CONF = os.path.expanduser("~/.config/AirPodsTrayApp/AirPodsTrayApp.conf")


def read_conf():
    info = {"deviceName": "AirPods", "earDetection": False}
    try:
        with open(CONF, "r", encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if line.startswith("deviceName="):
                    val = line.split("=", 1)[1].strip()
                    if val:
                        info["deviceName"] = val
                elif line.startswith("earDetection="):
                    val = line.split("=", 1)[1].strip().lower()
                    info["earDetection"] = val in ("1", "true", "yes")
    except Exception:
        pass
    return info


def set_conf_ear_detection(on: bool):
    val = "true" if on else "false"
    lines = []
    found = False
    try:
        with open(CONF, "r", encoding="utf-8") as f:
            lines = f.readlines()
    except Exception:
        lines = ["[DeviceInfo]\n"]
    out = []
    for line in lines:
        if line.strip().startswith("earDetection="):
            out.append(f"earDetection={val}\n")
            found = True
        else:
            out.append(line)
    if not found:
        if out and not out[-1].endswith("\n"):
            out[-1] += "\n"
        out.append(f"earDetection={val}\n")
    os.makedirs(os.path.dirname(CONF), exist_ok=True)
    with open(CONF, "w", encoding="utf-8") as f:
        f.writelines(out)


def run_busctl(*args):
    r = subprocess.run(["busctl", "--user", "--json=short", *args], capture_output=True, text=True, timeout=3)
    if r.returncode != 0 or not r.stdout.strip():
        return None
    try:
        return json.loads(r.stdout)
    except Exception:
        return None


def find_librepods_sni():
    data = run_busctl(
        "get-property",
        "org.kde.StatusNotifierWatcher",
        "/StatusNotifierWatcher",
        "org.kde.StatusNotifierWatcher",
        "RegisteredStatusNotifierItems",
    )
    if not data or not isinstance(data.get("data"), list):
        return None
    for item in data["data"]:
        if "/" not in item:
            continue
        svc, path = item.split("/", 1)
        path = "/" + path
        id_data = run_busctl("get-property", svc, path, "org.kde.StatusNotifierItem", "Id")
        if id_data and str(id_data.get("data", "")).lower() == "librepods":
            return svc, path
    return None


def get_menu_items(svc):
    data = run_busctl("call", svc, "/MenuBar", "com.canonical.dbusmenu", "GetLayout", "iias", "--", "0", "-1", "0")
    if not data or not isinstance(data.get("data"), list) or len(data["data"]) < 2:
        return []
    root = data["data"][1]
    if not isinstance(root, list) or len(root) < 3:
        return []
    items = []
    for child in root[2]:
        cdata = child.get("data") if isinstance(child, dict) else None
        if not isinstance(cdata, list) or len(cdata) < 2:
            continue
        mid = cdata[0]
        props = cdata[1] if isinstance(cdata[1], dict) else {}
        label = props.get("label", {}).get("data", "")
        tstate = props.get("toggle-state", {}).get("data", 0)
        items.append((mid, label, tstate))
    return items


def click_menu(svc, mid):
    subprocess.run(
        ["busctl", "--user", "call", svc, "/MenuBar", "com.canonical.dbusmenu", "Event", "isvu", str(mid), "clicked", "s", "", "0"],
        capture_output=True,
        timeout=3,
    )


def get_status():
    conf = read_conf()
    base = {
        "connected": False,
        "left": -1,
        "right": -1,
        "case": -1,
        "mode": "unknown",
        "conversation": False,
        "earDetection": conf["earDetection"],
        "deviceName": conf["deviceName"],
    }
    sni = find_librepods_sni()
    if not sni:
        return base
    svc, path = sni
    base["connected"] = True

    tt = run_busctl("get-property", svc, path, "org.kde.StatusNotifierItem", "ToolTip")
    if tt and isinstance(tt.get("data"), list) and len(tt["data"]) >= 3:
        text = str(tt["data"][2] or "")
        for key, label in (("left", "Left"), ("right", "Right"), ("case", "Case")):
            m = re.search(rf"{label}:\s*(\d+)%", text, re.I)
            if m:
                val = int(m.group(1))
                base[key] = val if 1 <= val <= 100 else -1

    mode_map = {
        "Off": "off",
        "Transparency": "transparency",
        "Adaptive": "adaptive",
        "Noise Cancellation": "anc",
    }
    for _mid, label, tstate in get_menu_items(svc):
        if label in mode_map and tstate == 1:
            base["mode"] = mode_map[label]
        elif "Conversational Awareness" in label:
            base["conversation"] = tstate == 1

    return base


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else "status"
    if cmd == "status":
        print(json.dumps(get_status()))
        return
    if cmd == "noise" and len(sys.argv) > 2:
        want = sys.argv[2].strip().lower()
        target_label = {
            "off": "Off",
            "transparency": "Transparency",
            "adaptive": "Adaptive",
            "anc": "Noise Cancellation",
        }.get(want)
        sni = find_librepods_sni()
        if target_label and sni:
            for mid, label, _tstate in get_menu_items(sni[0]):
                if label == target_label:
                    click_menu(sni[0], mid)
                    break
        print(json.dumps(get_status()))
        return
    if cmd == "conversation" and len(sys.argv) > 2:
        want = sys.argv[2].strip().lower()
        sni = find_librepods_sni()
        if sni:
            for mid, label, tstate in get_menu_items(sni[0]):
                if "Conversational Awareness" in label:
                    if want == "toggle" or (want in ("1", "true", "on", "yes") and tstate != 1) or (want in ("0", "false", "off", "no") and tstate == 1):
                        click_menu(sni[0], mid)
                    break
        print(json.dumps(get_status()))
        return
    if cmd == "eardetection" and len(sys.argv) > 2:
        on = sys.argv[2].strip().lower() in ("1", "true", "on", "yes")
        set_conf_ear_detection(on)
        print(json.dumps(get_status()))
        return
    print(json.dumps(get_status()))


if __name__ == "__main__":
    main()
PYEOF
