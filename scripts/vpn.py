#!/usr/bin/env python3
"""VPN profiles through NetworkManager (used by services/Vpn.qml).

vpn.py list             JSON list of the WireGuard and other VPN profiles
vpn.py import <file>    add a WireGuard .conf file
vpn.py create <name>    add a WireGuard profile from a config on stdin; an empty
                        PrivateKey gets a new key
vpn.py create-vpn       add an IPsec profile from JSON on stdin:
                        { type: strongswan | l2tp, name, data: {}, secrets: {} }
vpn.py pubkey <uuid>    print the public key of a WireGuard profile

import, create and create-vpn print JSON: { uuid, name, note }.
Keys only go through files in a private temporary folder and pipes, never through
command line arguments (other users could read those).
"""
import json
import os
import re
import subprocess
import sys
import tempfile

ENV = dict(os.environ, LC_ALL="C")


def run(*cmd, stdin=None):
    p = subprocess.run(cmd, input=stdin, capture_output=True, text=True, env=ENV)
    if p.returncode:
        raise RuntimeError((p.stderr or p.stdout).strip().removeprefix("Error: ") or cmd[0] + " failed")
    return p.stdout


def split_terse(line):
    """nmcli -t escapes ':' and '\\' with a backslash."""
    return [re.sub(r"\\(.)", r"\1", f) for f in re.findall(r"(?:^|(?<=:))((?:\\.|[^:\\])*)(?=:|$)", line)]


def connections():
    out = []
    for line in run("nmcli", "-t", "-f", "UUID,TYPE,AUTOCONNECT,STATE,DEVICE,NAME", "connection", "show").splitlines():
        f = split_terse(line)
        if len(f) == 6:
            out.append(dict(zip(("uuid", "type", "auto", "state", "device", "name"), f)))
    return out


def details(uuid):
    d = {}
    for line in run("nmcli", "-t", "connection", "show", uuid).splitlines():
        k, _, v = line.partition(":")
        d[k] = v
    return d


def received(device):
    try:
        with open(f"/sys/class/net/{device}/statistics/rx_bytes") as f:
            return int(f.read())
    except (OSError, ValueError):
        return 0


KINDS = {"strongswan": "IKEv2 (IPsec)", "l2tp": "L2TP/IPsec"}
PLUGIN_DIRS = ("/usr/lib/NetworkManager/VPN", "/etc/NetworkManager/VPN")


def plugins():
    return {k: any(os.path.exists(f"{d}/nm-{k}-service.name") for d in PLUGIN_DIRS) for k in KINDS}


def list_profiles():
    out = []
    for c in connections():
        if c["type"] not in ("wireguard", "vpn"):
            continue
        d = details(c["uuid"])
        peers = d.get("wireguard.peers", "")
        endpoint = re.search(r"endpoint=(\S+?)(?:[,;\s]|$)", peers)
        ips = re.search(r"allowed-ips=(\S+)", peers)
        addresses = [a for a in (d.get("ipv4.addresses", ""), d.get("ipv6.addresses", "")) if a]
        wireguard = c["type"] == "wireguard"
        service = d.get("vpn.service-type", "VPN").split(".")[-1]
        server = re.search(r"(?:^|, )(?:address|gateway) = ([^,]+)", d.get("vpn.data", ""))
        out.append({
            "uuid": c["uuid"], "name": c["name"],
            "wireguard": wireguard,
            "kind": "WireGuard" if wireguard else KINDS.get(service, service),
            "auto": c["auto"] == "yes",
            "active": c["state"] == "activated", "busy": c["state"] == "activating",
            "received": received(c["device"]) if c["device"] else 0,
            "address": ", ".join(addresses),
            "endpoint": endpoint.group(1) if endpoint else server.group(1).replace("\\", "") if server else "",
            "allTraffic": bool(ips and re.search(r"(^|[;,])(0\.0\.0\.0/0|::/0)", ips.group(1))),
        })
    return sorted(out, key=lambda p: (not p["active"], p["name"].lower()))


def check_name(name):
    existing = connections()
    if any(c["name"] == name for c in existing):
        raise RuntimeError(f'There already is a connection called "{name}".')
    return existing


def option(key, value):
    """key=value for nmcli's comma separated lists."""
    # Spaces at the start and end are dropped unless they are escaped too.
    return key + "=" + re.sub(r"([\\,]|^\s|\s$)", r"\\\1", value)


def add_vpn(spec):
    name, kind = spec["name"].strip(), spec["type"]
    if kind not in KINDS:
        raise RuntimeError("Unknown VPN type.")
    values = [name, *spec["data"].values(), *spec["secrets"].values()]
    if any(re.search(r"[\x00-\x1f]", v) for v in values):
        raise RuntimeError("A field contains a line break or another control character.")
    check_name(name)
    msg = run("nmcli", "connection", "add", "type", "vpn", "vpn-type", kind, "con-name", name, "autoconnect", "no",
              "vpn.data", ",".join(option(k, v) for k, v in spec["data"].items()))
    uuid = re.search(r"\(([0-9a-f-]{36})\)", msg).group(1)
    # Passwords go in through the interactive editor, which reads them from stdin.
    # (It cuts spaces off the end of a line, hence the comma after the last one.)
    secrets = ",".join(option(k, v) for k, v in spec["secrets"].items())
    if secrets:
        subprocess.run(["nmcli", "connection", "edit", uuid], capture_output=True, text=True, env=ENV,
                       input=f"set vpn.secrets {secrets},\nsave persistent\nquit\n")
        saved = run("nmcli", "-s", "-g", "vpn.secrets", "connection", "show", uuid)
        if any(k + " = " not in saved for k in spec["secrets"]):
            run("nmcli", "connection", "delete", uuid)
            raise RuntimeError("NetworkManager did not save the password.")
    return {"uuid": uuid, "name": name, "note": ""}


def add(name, text):
    name = name.strip() or "WireGuard"
    existing = check_name(name)
    if not re.search(r"^\s*\[Interface\]", text, re.M | re.I) or not re.search(r"^\s*\[Peer\]", text, re.M | re.I):
        raise RuntimeError("This is not a WireGuard profile: it needs an [Interface] and a [Peer] section.")

    # The file name becomes the interface name: at most 15 plain characters, and not in use.
    base = re.sub(r"[^A-Za-z0-9_-]+", "-", name).strip("-")[:12] or "wg"
    taken = set(os.listdir("/sys/class/net")) | {
        details(c["uuid"]).get("connection.interface-name") for c in existing if c["type"] == "wireguard"}
    iface, n = base, 1
    while iface in taken:
        iface, n = f"{base}{n}", n + 1

    with tempfile.TemporaryDirectory(prefix="qs-vpn-") as tmp:   # only readable by the user
        path = os.path.join(tmp, iface + ".conf")
        with open(path, "w") as f:
            f.write(text)
        try:
            msg = run("nmcli", "connection", "import", "type", "wireguard", "file", path)
        except RuntimeError as e:
            raise RuntimeError(str(e).replace(f"failed to import '{path}': ", "").replace(path + ":", "line ")) from None
    uuid = re.search(r"\(([0-9a-f-]{36})\)", msg).group(1)
    # NetworkManager connects a new profile at once; leave that to the user.
    try:
        run("nmcli", "connection", "modify", uuid, "connection.id", name, "connection.autoconnect", "no")
    finally:
        subprocess.run(["nmcli", "connection", "down", uuid], capture_output=True, env=ENV)

    note = ""
    if re.search(r"^\s*(Pre|Post)(Up|Down)\s*=", text, re.M | re.I):
        note = "The PreUp / PostUp / PreDown / PostDown commands in this file are not used by NetworkManager."
    return {"uuid": uuid, "name": name, "note": note}


def main():
    cmd, args = sys.argv[1], sys.argv[2:]
    if cmd == "list":
        print(json.dumps({"profiles": list_profiles(), "plugins": plugins()}))
    elif cmd == "import":
        try:
            with open(args[0], encoding="utf-8-sig") as f:
                text = f.read(1 << 20)
        except UnicodeDecodeError:
            raise RuntimeError("This is not a WireGuard profile.") from None
        print(json.dumps(add(os.path.splitext(os.path.basename(args[0]))[0], text)))
    elif cmd == "create":
        text = sys.stdin.read()
        if re.search(r"^PrivateKey = *$", text, re.M):
            key = run("wg", "genkey").strip()
            text = re.sub(r"^PrivateKey = *$", lambda m: "PrivateKey = " + key, text, count=1, flags=re.M)
        print(json.dumps(add(args[0], text)))
    elif cmd == "create-vpn":
        print(json.dumps(add_vpn(json.load(sys.stdin))))
    elif cmd == "pubkey":
        key = run("nmcli", "-s", "-g", "wireguard.private-key", "connection", "show", args[0])
        print(run("wg", "pubkey", stdin=key).strip())


try:
    main()
except (RuntimeError, OSError) as e:
    sys.exit(str(e))
