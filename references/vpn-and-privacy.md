---
title: "HolyArrs NAS VPN and Privacy"
description: "How the Proton VPN in gluetun is set up, how port forwarding reaches qBittorrent, how to swap the WireGuard key, the MTU fix, leak checks, and what HolyArrs itself sends to the internet."
trigger_phrases:
  - "is the vpn working"
  - "new proton vpn config"
  - "qbittorrent firewalled"
  - "holyarrs calling home"
importance_tier: normal
contextType: general
version: 1.0.0.0
---

# HolyArrs NAS VPN and Privacy

Downloading is a grey area for the operator, so privacy comes before convenience here. The rule is that nothing from qBittorrent or HolyArrs leaves from the home IP.

---

## 1. OVERVIEW

### Purpose

Explains the VPN design and the procedures that touch it: key swap, port sync, leak checks.

### When to Use

Read before changing anything in gluetun's settings, and for any "firewalled", "no peers", "slow" or "leak" question.

---

## 2. HOW THE VPN IS BUILT

gluetun runs Proton VPN over WireGuard in userspace (the DS224+ kernel has no WireGuard module, so gluetun logs "Kernel support does not exist"). Its settings in the compose file:

| Setting | Value | Why |
|---|---|---|
| `VPN_SERVICE_PROVIDER` / `VPN_TYPE` | `protonvpn` / `wireguard` | |
| `SERVER_COUNTRIES` | `Netherlands` | Close, fast. The key decides the account, gluetun picks the server |
| `PORT_FORWARD_ONLY` / `VPN_PORT_FORWARDING` | `on` / `on` | Only P2P servers that forward a port; without one qBittorrent is "firewalled" |
| `VPN_PORT_FORWARDING_UP_COMMAND` | wget to `127.0.0.1:8080/api/v2/app/setPreferences` | Puts the forwarded port into qBittorrent, binds it to the tunnel, turns UPnP and random port off |
| `FIREWALL_OUTBOUND_SUBNETS` | `192.168.1.0/24` | Lets HolyArrs reach Plex and qBittorrent on the LAN |
| `WIREGUARD_MTU` | `1320` | Fixes HTTPS failing about half the time through the tunnel (2026-11-18) while pings worked |
| Secret | `wireguard_private_key` file | The key is a Docker secret, never an environment variable |

Measured speed: about 667 Mbit/s through the VPN against 736 Mbit/s direct on a 1 Gbit/s line. The limit is the CPU doing userspace WireGuard, not Proton. HolyArrs and qBittorrent sharing one tunnel costs nothing extra.

---

## 3. PORT FORWARDING AND "FIREWALLED"

Proton gives a new forwarded port on each connection. gluetun writes it to `/tmp/gluetun/forwarded_port` and its up-command sets it in qBittorrent. If qBittorrent starts before the tunnel is up, it misses the port and stays "firewalled" with 0 DHT nodes until it restarts. `vpn-check.sh` fixes that by itself (see [automation.md](./automation.md)). By hand:

```bash
ssh -t nas 'sudo /bin/sh /volume1/docker/vpn-check.sh; sudo tail -3 /volume1/docker/update.log'
```

A healthy result reads `ok: qBittorrent connected <dht>, port <port>, public IP is the VPN's`. A line with "port unknown" means the port file was not there yet at that moment. The restart that follows still fixes it, so it is harmless.

---

## 4. SWAP THE WIREGUARD KEY

The current config is **<current config>** (since 2026-11-18). The old one, **<old config>**, should be revoked in the Proton account. After the operator says it is done, delete `/volume1/docker/qbittorrent/secrets/wireguard_private_key.old-<config>`.

New key procedure (proven 2026-11-18):
1. The operator creates a WireGuard config in Proton (platform GNU/Linux, **NAT-PMP on**, a P2P server) and saves the `.conf` to the Mac's Downloads.
2. Move the key without displaying it. Keep the trailing `=`: an `awk -F' *= *'` split cuts it, and gluetun then refuses the key with "illegal base64". The upload needs no root and must print `key-ok`. The install needs root, so the operator runs it and types the DSM password; it cannot share the upload's command, because a piped command gets no terminal for the password prompt.
   ```bash
   sed -n 's/^PrivateKey *= *//p' ~/Downloads/<file>.conf | tr -d '\r\n' | ssh nas 'umask 077; cat > /tmp/k && [ $(wc -c < /tmp/k) -eq 44 ] && echo key-ok || { rm -f /tmp/k; echo key-bad; }'
   ssh -t nas 'sudo cp -p /volume1/docker/qbittorrent/secrets/wireguard_private_key /volume1/docker/qbittorrent/secrets/wireguard_private_key.old && sudo install -o root -g root -m 600 /tmp/k /volume1/docker/qbittorrent/secrets/wireguard_private_key; rm -f /tmp/k'
   ```
3. Recreate: `ssh -t nas 'cd /volume1/docker/qbittorrent && sudo /usr/local/bin/docker compose up -d --force-recreate'`. If compose reports "dependency failed", run `up -d` once more.
4. Run `vpn-check.sh`, then the health check. Delete the `.conf` from Downloads.

---

## 5. LEAK CHECKS

- Home IP versus VPN IP: compare `curl -s https://www.cloudflare.com/cdn-cgi/trace` on the NAS host with the same inside `qbittorrent`. They must differ. An empty VPN answer means the VPN is down, which is safe: nothing can leave.
- `update.sh` and `vpn-check.sh` both stop qBittorrent if the two IPs are ever equal, and log `ALERT`.
- HolyArrs shares the same network, so the check covers it too. When HolyArrs moved into gluetun on 2026-11-17, a socket capture showed every internet connection leaving from `tun0` 10.2.0.2.
- Why `network_mode` and not a proxy: HolyArrs **ignores `HTTP_PROXY` on purpose** (its docs say so, and a test showed it reaching Knaben and TorrentsCSV directly). Its in-app Proxy setting exists, but sharing gluetun's network is stronger.

---

## 6. WHAT HOLYARRS SENDS OUT

| Outbound call | State | Decision |
|---|---|---|
| "Count this install" (per-country counter) | **Off** | Turned off 2026-11-17 after a Reddit post about calling home |
| Metadata server `api.holyarrs.com` (titles, posters, Explore rows) | On, "HolyArrs server" | The operator kept it on the recommendation: it sends lookups and, like any request, an IP, which is the VPN's. "Your own keys" or "Off" are the stricter choices |
| Update check to updates.holyarrs.com (api.github.com as fallback) | On, daily | Sends only `User-Agent: HolyArrs/<version>`, through the VPN |
| Trailer reader | Works, last good lookup shown on the health page | Turning trailers off is pending (see the open items) |
| Sources Knaben, TorrentsCSV | On | The searches themselves, through the VPN |
| Plugins (new in 1.3.0) | None installed | The log says this kernel cannot sandbox them (no Landlock), so they stay stopped unless the owner allows each one |

Every one of these leaves through the VPN, so none of them exposes the home IP.
