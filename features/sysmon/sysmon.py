#!/usr/bin/env python3
"""
sysmon.py
------------------------------------------------------------
Data for the System monitor: prints one JSON line per second while the
window is open (SystemMonitor.qml starts and stops it).

Everything is read straight from /proc and /sys, so nothing else (btop,
nvtop, lm_sensors) has to run.

HOW TO MODIFY:
- ANOTHER VALUE: add it to the dict in sample() and read it in
  SystemMonitor.qml (root.data.<name>).
- SLOWER / FASTER: the interval argument (seconds), default 1.

NOTE:
- CPU % of a process is of the whole machine (all cores = 100 %), like
  the Windows task manager.
- GPU % per process comes from /proc/<pid>/fdinfo (the drm-engine-*
  counters). Only your own processes can be read, which is where the
  GPU work is anyway.
- Apps are processes that have a window (hyprctl clients), grouped by
  program, e.g. "brave" with all its helper processes.
- Also: network and disk speed, every sensor (temperatures, fans),
  battery health, load average, and per process state, threads,
  priority, user and disk I/O. Network per program needs root, so it
  is not here.
"""

import glob
import json
import os
import pwd
import subprocess
import sys
import time

CLK = os.sysconf("SC_CLK_TCK")
PAGE = os.sysconf("SC_PAGE_SIZE")
NCPU = os.cpu_count() or 1
MY_UID = os.getuid()


def read(path, default=""):
    try:
        with open(path) as f:
            return f.read().strip()
    except OSError:
        return default


def read_int(path, default=0):
    try:
        return int(read(path))
    except ValueError:
        return default


# ---- static information ------------------------------------------------

def cpu_model():
    for line in read("/proc/cpuinfo").splitlines():
        if line.startswith("model name"):
            name = line.split(":", 1)[1].strip()
            for junk in ("(R)", "(TM)", "(tm)", " CPU", " Processor"):
                name = name.replace(junk, "")
            # "AMD Ryzen AI 9 HX 370 w/ Radeon 890M" -> drop the GPU part.
            return name.split(" w/ ")[0].split(" with ")[0].strip()
    return "CPU"


def boot_time():
    for line in read("/proc/stat").splitlines():
        if line.startswith("btime"):
            return int(line.split()[1])
    return 0


def find_gpu():
    """The first card with a busy counter (amdgpu), else the first card."""
    cards = sorted(glob.glob("/sys/class/drm/card[0-9]"))
    for card in cards:
        if os.path.exists(card + "/device/gpu_busy_percent"):
            return card + "/device"
    return cards[0] + "/device" if cards else ""


def gpu_name(device):
    if not device:
        return "GPU"
    slot = os.path.basename(os.path.realpath(device))
    try:
        out = subprocess.run(["lspci", "-mm", "-s", slot], capture_output=True, text=True, timeout=2).stdout
        # Slot "Class" "Vendor" "Device" ...
        parts = out.split('"')
        if len(parts) >= 6:
            name = parts[5]
            # "Strix [Radeon 880M / 890M]" -> "Radeon 880M / 890M"
            if "[" in name and "]" in name:
                name = name[name.index("[") + 1:name.rindex("]")]
            return name
    except (OSError, subprocess.SubprocessError):
        pass
    driver = os.path.basename(os.path.realpath(device + "/driver"))
    return {"amdgpu": "AMD GPU", "i915": "Intel GPU", "xe": "Intel GPU"}.get(driver, "GPU")


def hwmon_by_name(names):
    for hw in glob.glob("/sys/class/hwmon/hwmon*"):
        if read(hw + "/name") in names:
            return hw
    return ""


# ---- per-sample readers ------------------------------------------------

def cpu_times():
    """[(busy, total)] for the whole CPU first, then each core."""
    out = []
    for line in read("/proc/stat").splitlines():
        if not line.startswith("cpu"):
            break
        values = [int(v) for v in line.split()[1:]]
        idle = values[3] + (values[4] if len(values) > 4 else 0)
        total = sum(values[:8])
        out.append((total - idle, total))
    return out


def cpu_temp(hw):
    if not hw:
        return None
    # k10temp: temp1 is Tctl; coretemp: temp1 is the package.
    value = read_int(hw + "/temp1_input", -1)
    return round(value / 1000) if value >= 0 else None


def cpu_freq():
    freqs = [read_int(p) for p in glob.glob("/sys/devices/system/cpu/cpu[0-9]*/cpufreq/scaling_cur_freq")]
    freqs = [f for f in freqs if f > 0]
    return round(sum(freqs) / len(freqs) / 1e6, 1) if freqs else None


def memory():
    info = {}
    for line in read("/proc/meminfo").splitlines():
        key, _, rest = line.partition(":")
        info[key] = int(rest.split()[0]) * 1024 if rest.strip() else 0
    total = info.get("MemTotal", 0)
    used = total - info.get("MemAvailable", 0)
    return {"used": used, "total": total, "swapUsed": info.get("SwapTotal", 0) - info.get("SwapFree", 0), "swapTotal": info.get("SwapTotal", 0)}


def battery():
    bats = sorted(glob.glob("/sys/class/power_supply/BAT*"))
    if not bats:
        return None
    b = bats[0]
    power = read_int(b + "/power_now", -1)
    if power < 0:
        current = read_int(b + "/current_now", -1)
        voltage = read_int(b + "/voltage_now", -1)
        power = current * voltage / 1e6 if current >= 0 and voltage >= 0 else 0
    watts = power / 1e6
    status = read(b + "/status", "Unknown")
    energy = read_int(b + "/energy_now", -1)
    if energy < 0:
        charge = read_int(b + "/charge_now", -1)
        voltage = read_int(b + "/voltage_now", -1)
        energy = charge * voltage / 1e6 if charge >= 0 and voltage >= 0 else -1
    hours = None
    if status == "Discharging" and watts > 0.3 and energy > 0:
        hours = energy / 1e6 / watts
    full = read_int(b + "/energy_full", -1)
    design = read_int(b + "/energy_full_design", -1)
    if full < 0 or design <= 0:
        full = read_int(b + "/charge_full", -1)
        design = read_int(b + "/charge_full_design", -1)
    health = round(100 * full / design) if full > 0 and design > 0 else None
    cycles = read_int(b + "/cycle_count", -1)
    return {"watts": round(watts, 1), "percent": read_int(b + "/capacity"), "status": status, "hoursLeft": round(hours, 1) if hours else None,
            "health": health, "cycles": cycles if cycles > 0 else None}


def disk():
    st = os.statvfs("/")
    total = st.f_blocks * st.f_frsize
    free = st.f_bavail * st.f_frsize
    return {"used": total - free, "total": total, "free": free}


def gpu_static_sample(device, hw):
    if not device:
        return None
    vram_used = read_int(device + "/mem_info_vram_used")
    vram_total = read_int(device + "/mem_info_vram_total")
    gtt_used = read_int(device + "/mem_info_gtt_used")
    gtt_total = read_int(device + "/mem_info_gtt_total")
    clock = None
    max_clock = None
    for line in read(device + "/pp_dpm_sclk").splitlines():
        # "1: 600Mhz *"
        try:
            mhz = int(line.split(":")[1].strip().split("Mhz")[0].split("MHz")[0])
        except (IndexError, ValueError):
            continue
        max_clock = max(max_clock or 0, mhz)
        if line.strip().endswith("*"):
            clock = mhz
    temp = read_int(hw + "/temp1_input", -1) if hw else -1
    power = -1
    if hw:
        power = read_int(hw + "/power1_average", -1)
        if power < 0:
            power = read_int(hw + "/power1_input", -1)
    return {
        "busy": read_int(device + "/gpu_busy_percent", 0),
        "vramUsed": vram_used,
        "vramTotal": vram_total,
        "gttUsed": gtt_used,
        "gttTotal": gtt_total,
        "clock": clock,
        "maxClock": max_clock,
        "temp": round(temp / 1000) if temp >= 0 else None,
        "watts": round(power / 1e6, 1) if power >= 0 else None,
    }


def net_counters():
    """{interface: (rx bytes, tx bytes)} without loopback and virtual links."""
    out = {}
    for line in read("/proc/net/dev").splitlines()[2:]:
        name, _, rest = line.partition(":")
        name = name.strip()
        if name == "lo" or not os.path.exists("/sys/class/net/%s/device" % name):
            continue
        values = rest.split()
        out[name] = (int(values[0]), int(values[8]))
    return out


def net_kind(name):
    return "wifi" if os.path.exists("/sys/class/net/%s/wireless" % name) else "ethernet"


def disk_counters():
    """{disk: (read bytes, written bytes)} for whole disks (not partitions)."""
    out = {}
    for line in read("/proc/diskstats").splitlines():
        parts = line.split()
        if len(parts) < 10:
            continue
        name = parts[2]
        if not os.path.exists("/sys/block/%s/device" % name):
            continue
        out[name] = (int(parts[5]) * 512, int(parts[9]) * 512)
    return out


def sensors():
    """Every temperature and fan the kernel knows about."""
    out = []
    for hw in sorted(glob.glob("/sys/class/hwmon/hwmon*")):
        chip = read(hw + "/name", "sensor")
        for path in sorted(glob.glob(hw + "/temp*_input")):
            value = read_int(path, -1)
            if value <= 0:
                continue
            label = read(path.replace("_input", "_label")) or chip
            out.append({"kind": "temp", "chip": chip, "label": label, "value": round(value / 1000)})
        for path in sorted(glob.glob(hw + "/fan*_input")):
            value = read_int(path, -1)
            if value < 0:
                continue
            label = read(path.replace("_input", "_label")) or chip + " fan"
            out.append({"kind": "fan", "chip": chip, "label": label, "value": value})
    return out


def load_average():
    parts = read("/proc/loadavg", "0 0 0 0/0").split()
    threads = int(parts[3].split("/")[1]) if "/" in parts[3] else 0
    return [float(parts[0]), float(parts[1]), float(parts[2])], threads


def process_io(pid):
    """(read bytes, written bytes) from storage, own processes only."""
    read_bytes = write_bytes = 0
    for line in read("/proc/%d/io" % pid).splitlines():
        key, _, value = line.partition(":")
        if key == "read_bytes":
            read_bytes = int(value)
        elif key == "write_bytes":
            write_bytes = int(value)
    return read_bytes, write_bytes


USERS = {}


def user_name(uid):
    if uid not in USERS:
        try:
            USERS[uid] = pwd.getpwuid(uid).pw_name
        except KeyError:
            USERS[uid] = str(uid)
    return USERS[uid]


def window_pids():
    try:
        out = subprocess.run(["hyprctl", "clients", "-j"], capture_output=True, text=True, timeout=2).stdout
        return {c.get("pid") for c in json.loads(out or "[]")}
    except (OSError, ValueError, subprocess.SubprocessError):
        return set()


# ---- processes ---------------------------------------------------------

def gpu_clients(pid):
    """{client id: (gpu ns, decode ns, encode ns, vram bytes)} for one process."""
    clients = {}
    fd_dir = "/proc/%d/fd" % pid
    try:
        fds = os.listdir(fd_dir)
    except OSError:
        return clients
    for fd in fds:
        try:
            if not os.readlink(fd_dir + "/" + fd).startswith("/dev/dri/"):
                continue
        except OSError:
            continue
        info = read("/proc/%d/fdinfo/%s" % (pid, fd))
        cid = None
        gpu = dec = enc = vram = 0
        for line in info.splitlines():
            key, _, value = line.partition(":")
            value = value.strip()
            if key == "drm-client-id":
                cid = value
            elif key.startswith("drm-engine-"):
                ns = int(value.split()[0]) if value else 0
                engine = key[len("drm-engine-"):]
                if engine in ("gfx", "render", "compute"):
                    gpu += ns
                elif engine.startswith("enc"):
                    enc += ns
                elif engine.startswith(("dec", "vcn", "video", "jpeg")):
                    dec += ns
            elif key in ("drm-memory-vram", "drm-resident-vram0", "drm-resident-local0"):
                parts = value.split()
                if parts:
                    mult = {"KiB": 1024, "MiB": 1024 ** 2, "GiB": 1024 ** 3}.get(parts[1] if len(parts) > 1 else "", 1)
                    vram = int(parts[0]) * mult
        if cid is not None:
            clients[cid] = (gpu, dec, enc, vram)
    return clients


def processes():
    """{pid: info} for every process."""
    out = {}
    for name in os.listdir("/proc"):
        if not name.isdigit():
            continue
        pid = int(name)
        stat = read("/proc/%d/stat" % pid)
        if not stat:
            continue
        try:
            comm = stat[stat.index("(") + 1:stat.rindex(")")]
            fields = stat[stat.rindex(")") + 2:].split()
            ticks = int(fields[11]) + int(fields[12])
            ppid = int(fields[1])
            start = int(fields[19])
            rss = int(fields[21]) * PAGE
            state = fields[0]
            nice = int(fields[16])
            threads = int(fields[17])
            uid = os.stat("/proc/%d" % pid).st_uid
        except (ValueError, IndexError, OSError):
            continue
        # Kernel threads have no memory and no command line.
        if rss == 0 and ppid in (0, 2):
            continue
        out[pid] = {"comm": comm, "ticks": ticks, "ppid": ppid, "start": start, "rss": rss, "uid": uid,
                    "state": state, "nice": nice, "threads": threads}
    return out


def program_name(pid, comm):
    """The program a process belongs to: its executable's file name."""
    try:
        exe = os.path.basename(os.readlink("/proc/%d/exe" % pid))
        exe = exe.replace(" (deleted)", "")
        # Wrapped binaries: ".quickshell-wrapped" -> "quickshell".
        if exe.startswith(".") and exe.endswith("-wrapped"):
            exe = exe[1:-len("-wrapped")]
        if exe:
            return exe
    except OSError:
        pass
    return comm


def command_line(pid):
    raw = read("/proc/%d/cmdline" % pid)
    return raw.replace("\0", " ").strip()


def main():
    interval = float(sys.argv[1]) if len(sys.argv) > 1 else 1.0
    btime = boot_time()
    model = cpu_model()
    cpu_hw = hwmon_by_name(("k10temp", "coretemp", "zenpower", "cpu_thermal"))
    device = find_gpu()
    gpu_hw = ""
    for hw in glob.glob(device + "/hwmon/hwmon*") if device else []:
        gpu_hw = hw
    name_of_gpu = gpu_name(device)
    names = {}
    commands = {}

    prev_cpu = cpu_times()
    prev_procs = processes()
    prev_gpu = {}
    prev_io = {}
    prev_net = net_counters()
    prev_disk = disk_counters()
    prev_time = time.monotonic()
    windows = window_pids()
    tick = 0

    while True:
        time.sleep(interval)
        now = time.monotonic()
        elapsed = max(0.001, now - prev_time)
        tick += 1
        if tick % 5 == 0:
            windows = window_pids()

        times = cpu_times()
        usage = []
        for (busy, total), (pbusy, ptotal) in zip(times, prev_cpu):
            usage.append(round(100 * (busy - pbusy) / max(1, total - ptotal), 1))

        procs = processes()
        gpu_now = {}
        io_now = {}
        rows = []
        for pid, p in procs.items():
            before = prev_procs.get(pid)
            cpu = 0.0
            if before and before["start"] == p["start"]:
                cpu = 100 * (p["ticks"] - before["ticks"]) / (elapsed * CLK * NCPU)
            mine = p["uid"] == MY_UID
            gpu = dec = enc = vram = 0
            io_read = io_write = 0
            if mine:
                for cid, (g, d, e, v) in gpu_clients(pid).items():
                    key = (pid, cid)
                    gpu_now[key] = (g, d, e)
                    pg, pd, pe = prev_gpu.get(key, (g, d, e))
                    gpu += 100 * (g - pg) / (elapsed * 1e9)
                    dec += 100 * (d - pd) / (elapsed * 1e9)
                    enc += 100 * (e - pe) / (elapsed * 1e9)
                    vram += v
                r, w = process_io(pid)
                io_now[pid] = (p["start"], r, w)
                before_io = prev_io.get(pid)
                if before_io and before_io[0] == p["start"]:
                    io_read = max(0, (r - before_io[1]) / elapsed)
                    io_write = max(0, (w - before_io[2]) / elapsed)
            if pid not in names:
                names[pid] = program_name(pid, p["comm"]) if mine else p["comm"]
                commands[pid] = command_line(pid)
            rows.append({
                "pid": pid,
                "ppid": p["ppid"],
                "name": p["comm"],
                "program": names[pid],
                "command": commands[pid],
                "cpu": round(max(0.0, cpu), 1),
                "memory": p["rss"],
                "gpu": round(max(0.0, min(100.0, gpu)), 1),
                "decode": round(max(0.0, min(100.0, dec)), 1),
                "encode": round(max(0.0, min(100.0, enc)), 1),
                "state": p["state"],
                "nice": p["nice"],
                "threads": p["threads"],
                "user": user_name(p["uid"]),
                "ioRead": int(io_read),
                "ioWrite": int(io_write),
                "vram": vram,
                "started": btime + p["start"] // CLK,
                "mine": mine,
                "window": pid in windows,
            })
        # Forget processes that are gone.
        for pid in list(names):
            if pid not in procs:
                names.pop(pid, None)
                commands.pop(pid, None)

        gpu = gpu_static_sample(device, gpu_hw)
        if gpu is not None:
            gpu["name"] = name_of_gpu
            gpu["decode"] = round(min(100.0, sum(r["decode"] for r in rows)), 1)
            gpu["encode"] = round(min(100.0, sum(r["encode"] for r in rows)), 1)

        net = net_counters()
        interfaces = []
        for name, (rx, tx) in net.items():
            prx, ptx = prev_net.get(name, (rx, tx))
            interfaces.append({
                "name": name,
                "kind": net_kind(name),
                "up": read("/sys/class/net/%s/operstate" % name) == "up",
                "rx": int(max(0, rx - prx) / elapsed),
                "tx": int(max(0, tx - ptx) / elapsed),
            })
        disks = disk_counters()
        disk_read = disk_write = 0
        for name, (r, w) in disks.items():
            pr, pw = prev_disk.get(name, (r, w))
            disk_read += max(0, r - pr) / elapsed
            disk_write += max(0, w - pw) / elapsed
        load, threads = load_average()

        sample = {
            "time": int(time.time()),
            "uptime": int(float(read("/proc/uptime", "0").split()[0])),
            "cpu": {
                "model": model,
                "cores": NCPU,
                "usage": usage[0] if usage else 0,
                "perCore": usage[1:],
                "temp": cpu_temp(cpu_hw),
                "ghz": cpu_freq(),
                "profile": read("/sys/firmware/acpi/platform_profile") or None,
                "load": load,
                "threads": threads,
                "processes": len(rows),
            },
            "network": {
                "interfaces": interfaces,
                "rx": sum(i["rx"] for i in interfaces),
                "tx": sum(i["tx"] for i in interfaces),
            },
            "diskIo": {"read": int(disk_read), "write": int(disk_write)},
            "sensors": sensors(),
            "memory": memory(),
            "gpu": gpu,
            "battery": battery(),
            "disk": disk(),
            "processes": rows,
        }
        print(json.dumps(sample, separators=(",", ":")), flush=True)

        prev_cpu = times
        prev_procs = procs
        prev_gpu = gpu_now
        prev_io = io_now
        prev_net = net
        prev_disk = disks
        prev_time = now


if __name__ == "__main__":
    try:
        main()
    except (BrokenPipeError, KeyboardInterrupt):
        pass
