---
title: "HolyArrs NAS Access"
description: "How a session reaches every part of the NAS: the SSH alias and its password-only login, root through the temporary sudoers file, DSM's synowebapi, the Aside browser for HolyArrs pages, the qBittorrent and Plex APIs, and the secret-handling rules."
trigger_phrases:
  - "ssh to the nas"
  - "permission denied nas"
  - "how do i log in to the nas"
  - "aside holyarrs settings"
importance_tier: normal
contextType: general
version: 1.0.0.0
---

# HolyArrs NAS Access

How to get in, what each route can do, and which secrets never pass through a session.

---

## 1. OVERVIEW

### Purpose

Saves the next session from rediscovering the access routes, including the ones that fail in non-obvious ways.

### When to Use

Read before the first command that touches the NAS. Every route here is LAN-only: the Mac must be at home.

---

## 2. SSH

The Mac's `~/.ssh/config` has a `Host nas` entry: HostName 192.168.1.10, Port <ssh-port>, the operator's DSM user, `ControlMaster auto`, `ControlPath ~/.ssh/cm-nas`, `ControlPersist 4h`. The username is in that file. Do not copy it into chat or into requests to outside services.

There is **no SSH key**. Login is by the DSM password, which only the operator types. A session works through the operator's open control socket:

1. Test it without prompting: `ssh -o BatchMode=yes -o ConnectTimeout=5 nas true`. Exit 0 means it is open.
2. `Permission denied (publickey,password)` means the 4-hour socket expired. Ask the operator to type `! ssh -fN nas` in the Claude Code prompt and enter their password. Never try to type or store the password yourself.
3. Then run commands as `ssh nas '<command>'`. Keep each command on one line. Long multi-line pastes broke for the operator before.

The socket closes 4 hours after it opened, mid-task included. Re-test before a long step.

---

## 3. ROOT ON THE NAS

Root needs the operator's DSM password. There is no passwordless sudo rule, by design, so `sudo -n true` fails. Do not ask for one.

- Every root command is written as `ssh -t nas 'sudo ...'`. A session cannot type the password, so it hands the operator that one line to run in Terminal (or as `! ssh -t nas 'sudo ...'` in the Claude Code prompt), and reads the result back.
- Several `sudo` calls inside one `ssh -t` command ask for the password once.
- A command that pipes data into `ssh` gets no terminal for the prompt. Split it: the non-root part first, then the root part as its own `ssh -t` line.
- Without root, a session can still run the LAN checks, read the storage mirror and use the HolyArrs and qBittorrent web pages.

DSM specifics:
- `sudo` has no `/usr/local/bin`, `/usr/syno/bin` or `/usr/syno/sbin` on its PATH. Use full paths: `/usr/local/bin/docker`, `/usr/syno/bin/synowebapi`, `/usr/syno/bin/synopkg`, `/usr/syno/sbin/synoshare`.
- There is no `visudo`. Never edit `/etc/sudoers` itself.
- The backups folder and the secrets folder are root-only, so `ls` and `tar -t` on them need `sudo`.

---

## 4. DSM WEB API FROM THE SHELL

`sudo /usr/syno/bin/synowebapi --exec api=<API> method=<m> version=<v> key=value ...` calls DSM's own API as root. JSON values are passed as quoted strings. These calls were proven to work:

| Task | Call |
|---|---|
| List scheduled tasks | `api=SYNO.Core.TaskScheduler method=list version=2` |
| Run a scheduled task now | `api=SYNO.Core.TaskScheduler method=run version=2 tasks='[{"id":9,"real_owner":"root"}]'` |
| Create a daily script task | `method=create version=4` with `schedule` `repeat_date` 1001 (daily) or 1002 (weekly) and `"monthly_week":[]` |
| List and run boot-up tasks | `api=SYNO.Core.EventScheduler method=list version=1`, `method=run version=1 task_name='"holyarrs-vpn-check-at-boot"'` |
| Home Assistant VM state | `api=SYNO.Virtualization.Guest method=list version=1` |
| Firewall state | `api=SYNO.Core.Security.Firewall method=get version=1` |

The firewall cannot be applied from the shell. `Profile.Apply` fails with error 1103 ("would block admin client") because a command-line call has no client address, and DSM rolls the change back. Firewall rules are the operator's job in Control Panel, Security, Firewall.

Packages: `sudo /usr/syno/bin/synopkg list --name`, `synopkg version <pkg>`, `synopkg uninstall <pkg>`. A package whose INFO has `ctl_uninstall="no"` is a system package and cannot be removed.

---

## 5. HOLYARRS PAGES THROUGH THE ASIDE BROWSER

HolyArrs settings live in its web UI, not in a file. The Aside browser on the Mac is signed in to HolyArrs, and the `aside` CLI drives it:

```bash
aside repl 'const p = await openTab("http://192.168.1.10:6262/settings/health"); await sleep(6000); console.log((await p.locator("main").innerText()).slice(0, 2000));'
```

Rules and gotchas:
- Touch only tabs on `192.168.1.*`. Every other tab in Aside is the operator's private browsing.
- Open a fresh tab per call with `openTab`. Tabs vanish and CDP calls time out now and then. Retry once, then report.
- Some switches save on their own. Others need the section's **Save** button. An XPath ancestor locator throws a DOMException. To find the right Save, take the first Save button that comes after the element in the document (`compareDocumentPosition`).
- Reload the page and read the value back after every change.
- DSM in Aside stops at a certificate privacy error on 5001, and 5000 redirects there. Use synowebapi over SSH for DSM instead.

Settings page addresses are in [holyarrs-settings.md](./holyarrs-settings.md).

---

## 6. QBITTORRENT, PLEX AND GLUETUN

- qBittorrent API, no login needed from inside the container: `ssh -t nas 'sudo /usr/local/bin/docker exec qbittorrent curl -s http://localhost:8080/api/v2/transfer/info'`. Also `app/preferences`. To change preferences, POST through gluetun: `docker exec gluetun wget -qO- --post-data 'json={...}' http://127.0.0.1:8080/api/v2/app/setPreferences`.
- The qBittorrent web UI login (user `admin`) is in the operator's Proton Pass.
- Forwarded port: `docker exec gluetun cat /tmp/gluetun/forwarded_port`.
- Public IP as the internet sees it: `curl -s https://www.cloudflare.com/cdn-cgi/trace` (line `ip=`). Run it on the NAS host for the home IP and in `qbittorrent` for the VPN IP. Do not use ipinfo.io: it rate-limits and gave false failures.
- Plex local API: the Plex token is read on the NAS only and never printed or written to a file.

---

## 7. SECRETS AND PRIVACY RULES

These bind every session:
1. Never print, echo, `cat` or write a password, token or key into chat, a file or a command line that shows it. The WireGuard key goes file to file on the NAS without display. Do not pass secrets through `aside repl`.
2. Passwords live in the operator's Proton Pass. The operator types them; a session never asks for them in chat.
3. The operator's name, email, DSM username and home IP stay out of requests to outside services.
4. Treat the DSM password as exposed (it showed in a screenshot on 2026-11-16) until the operator confirms they changed it.
