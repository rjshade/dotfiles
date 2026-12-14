# Run on a fi-dev server by fi-dev-top (ssh HOST python3 - < this file).
# Prints one JSON object: machine stats, sampled over one second, and the
# server's Rex sessions with what Claude is doing in each.
import json
import os
import shutil
import subprocess
import time


def cpu_times():
    with open("/proc/stat") as f:
        fields = [int(x) for x in f.readline().split()[1:]]
    idle = fields[3] + fields[4]
    return sum(fields), idle


def disk_bytes():
    # Sectors read and written on whole disks (not partitions), 512 bytes each
    disks = {d for d in os.listdir("/sys/block") if not d.startswith(("loop", "ram", "zram"))}
    read = written = 0
    with open("/proc/diskstats") as f:
        for line in f:
            p = line.split()
            if p[2] in disks:
                read += int(p[5]) * 512
                written += int(p[9]) * 512
    return read, written


def net_bytes():
    rx = tx = 0
    with open("/proc/net/dev") as f:
        for line in list(f)[2:]:
            iface, data = line.split(":", 1)
            if iface.strip() in ("lo",) or iface.strip().startswith(("docker", "br-", "veth")):
                continue
            p = data.split()
            rx += int(p[0])
            tx += int(p[8])
    return rx, tx


def meminfo():
    info = {}
    with open("/proc/meminfo") as f:
        for line in f:
            k, v = line.split(":", 1)
            info[k] = int(v.split()[0]) * 1024
    return info["MemTotal"], info["MemTotal"] - info["MemAvailable"]


def rex(*args):
    r = subprocess.run(["rex", "--autostart=false", *args], capture_output=True, text=True, timeout=20)
    if r.returncode != 0:
        raise RuntimeError(r.stderr.strip() or r.stdout.strip())
    return json.loads(r.stdout) if r.stdout.strip() else {}


def sessions():
    out = []
    for s in rex("ls", "--json").get("sessions", []):
        view = rex("session", "inspect", s["session_id"], "--json")
        panes = []
        for w in view.get("windows", []):
            for layer in w.get("layers", []):
                for b in layer.get("blocks", []):
                    if b.get("creator_name") != "com.superlogical.terminal":
                        continue
                    bid = b["block_id"]
                    pane = {"block_id": bid, "label": b.get("label", "")}
                    try:
                        proc = rex("block", "call", "-b", bid, "process")
                        fg = proc.get("foreground") or proc.get("child") or {}
                        pane["cwd"] = fg.get("cwd", "")
                        pane["program"] = fg.get("argv0") or fg.get("name", "")
                    except Exception:
                        pass
                    try:
                        recs = rex("block", "call", "-b", bid, "program_status").get("records", [])
                        # The record without an id is the program's own; ones with
                        # an id are its tasks, such as Claude's background shells
                        main = next((r for r in recs if "id" not in r), recs[0] if recs else None)
                        if main:
                            pane["state"] = main.get("state", "")
                            pane["app"] = main.get("effective_app") or main.get("app", "")
                            pane["msg"] = main.get("msg") or main.get("title") or ""
                            pane["updated_at"] = max(r.get("updated_at", "") for r in recs)
                        pane["tasks"] = [r.get("title", "") for r in recs if "id" in r and r.get("state") == "working"]
                    except Exception:
                        pass
                    panes.append(pane)
        clients = [c for c in view.get("clients", []) if c.get("info", {}).get("kind") == "app"]
        out.append({"session_id": s["session_id"], "label": s.get("label", ""), "panes": panes, "attached": len(clients)})
    return out


def main():
    t0, i0 = cpu_times()
    d0 = disk_bytes()
    n0 = net_bytes()
    start = time.monotonic()
    time.sleep(1)
    elapsed = time.monotonic() - start
    t1, i1 = cpu_times()
    d1 = disk_bytes()
    n1 = net_bytes()

    mem_total, mem_used = meminfo()
    disk = shutil.disk_usage("/")
    with open("/proc/uptime") as f:
        uptime = float(f.read().split()[0])
    result = {
        "cpus": os.cpu_count(),
        "load": os.getloadavg(),
        "cpu_pct": 100.0 * (1 - (i1 - i0) / max(t1 - t0, 1)),
        "mem_total": mem_total,
        "mem_used": mem_used,
        "disk_total": disk.total,
        "disk_used": disk.used,
        "disk_read_bps": (d1[0] - d0[0]) / elapsed,
        "disk_write_bps": (d1[1] - d0[1]) / elapsed,
        "net_rx_bps": (n1[0] - n0[0]) / elapsed,
        "net_tx_bps": (n1[1] - n0[1]) / elapsed,
        "uptime": uptime,
        "claude_version": "",
        "sessions": [],
    }
    try:
        r = subprocess.run(["claude", "--version"], capture_output=True, text=True, timeout=10)
        result["claude_version"] = r.stdout.split()[0] if r.stdout else ""
    except Exception:
        pass
    try:
        result["sessions"] = sessions()
    except Exception as e:
        result["rex_error"] = str(e)
    print(json.dumps(result))


main()
