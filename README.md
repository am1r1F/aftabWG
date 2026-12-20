<div align="center">

<img src="docs/screenshots/logo.png" width="110" alt="AFTAB logo">

# AFTAB

### Your own VPN panel. One command to install, everything managed from your browser.

WireGuard and AmneziaWG · traffic limits and end dates · QR codes and share links · optional bridge in Iran

[![Release](https://img.shields.io/github/v/release/am1r1F/aftabWG?label=release&color=d9541e)](https://github.com/am1r1F/aftabWG/releases)
[![Stars](https://img.shields.io/github/stars/am1r1F/aftabWG?color=d9541e)](https://github.com/am1r1F/aftabWG/stargazers)
[![Downloads](https://img.shields.io/github/downloads/am1r1F/aftabWG/total?color=d9541e)](https://github.com/am1r1F/aftabWG/releases)
[![Free to use](https://img.shields.io/badge/license-free%20to%20use-d9541e)](EULA.md)

**[Manual](https://wg.aftabsoft.ltd/manual/en/)** · **[Support](https://t.me/aftabWG)** · **[Install](#install)** · **[What you get](#what-you-get)** · **[What's new](WHATSNEW.md)** · **[API](https://wg.aftabsoft.ltd/manual/en/reference/api/)** · **[فارسی](README.fa.md)**

<br>

<img src="docs/screenshots/overview.png" alt="The AFTAB Overview: server load, 14 days of traffic, what needs attention, recent activity" width="860">

<br>

**⭐ Like it? [Star AFTAB on GitHub](https://github.com/am1r1F/aftabWG). It is one click, it is free, and it helps other people find it.**

</div>

---

## Install

You need a rented Linux server (a "VPS"). No programming is needed: you copy one line, paste it, and answer two questions.

### 1. Get a server

Any of these systems works. **Ubuntu 22.04 or 24.04** is the easiest choice.

| System                                                 | CPU                 |
| ------------------------------------------------------ | ------------------- |
| Debian 12, 13 · Ubuntu 22.04, 24.04                    | amd64, arm64, armv7 |
| RHEL, Rocky Linux, AlmaLinux, Oracle Linux 9+ · Fedora | amd64, arm64        |

When you rent it, choose a **KVM** or **Xen** server (not OpenVZ or LXC). It needs Linux 5.6 or newer, and every system above has that.

Will your users be in Iran? Rent the server **outside** Iran. You can add a bridge inside Iran later ([see below](#users-in-iran-add-a-bridge)).

### 2. Open a terminal on the server

Your provider gives you the server's IP address and a user name. On a Mac, open **Terminal**. On Windows, open **PowerShell**. Then type:

```bash
ssh root@YOUR_SERVER_IP
```

Replace `root` with your own user name if the provider gave you a different one.

> **About `sudo`:** the commands below start with `sudo`, which means "run this as the administrator". If you are logged in as `root`, you can leave `sudo` out.

### 3. Paste the install line

Copy the whole line, paste it into the terminal, and press Enter:

```bash
sudo bash -c "$(curl -fsSL https://raw.githubusercontent.com/am1r1F/aftabWG/main/install.sh)"
```

You are asked two things:

1. **The licence.** Read the [licence](EULA.md) and type `yes`.
2. **HTTPS** (a padlock for your panel). Pick one:
   ```
   1) A domain that points to this server
   2) This server's IP address (a 6-day certificate, renewed automatically)
   3) Not now
   ```
   No domain? Choose **2**. You can change it later ([more about HTTPS](#https-the-padlock)).

Nothing else needs to be set up. The installer downloads the right version for your server, checks its signature, and avoids any ports and subnets already in use (an existing WireGuard, OpenVPN, Docker…). Nothing is compiled on your server.

### 4. Save what it prints

At the end the installer shows:

- the **panel address**, with a random port and a secret path
- a random **username and password**
- the **ports to open** if your provider has a firewall page (more below)

**Save the password now. It is not shown again.** If you lose it: `sudo aftab reset-admin` makes a new one.

### 5. Open the panel and connect

1. Open the panel address in your browser and sign in.
2. In **Clients**, find `default` and choose **Copy subscription link**. On a phone, open **More actions** in that row first.
3. Open the link on your device and install **AmneziaVPN** from the subscription page. The WireGuard app cannot open the default AmneziaWG config.
4. Choose **Show QR code**. Tap the code to copy the key, paste it into AmneziaVPN and connect. If the code is on another screen, scan it with AmneziaVPN.

The page shows usage and limits. **Download all configs** saves a ZIP with a file for each enabled way to connect.

**Your provider has a firewall?** Open the ports the installer printed: the panel and share-link ports (TCP) and the VPN port (UDP). If the server itself runs ufw or firewalld, AFTAB opens its ports there for you. When a port changes, AFTAB removes only rules it added itself. Rules you added stay in place.

### HTTPS (the padlock)

A domain needs a DNS **A record** pointing to the server. Both choices need **TCP port 80** open for a few seconds while the free Let's Encrypt certificate is issued. AFTAB renews it by itself.

You can also do it later:

- **In the panel:** Settings → Panel → Get a certificate
- **A domain:** `sudo aftab ssl domain vpn.example.com`
- **The server's IP address:** `sudo aftab ssl ip`
- **A domain on Cloudflare** (no port 80 needed, works behind the Cloudflare proxy): `sudo aftab ssl cloudflare vpn.example.com`, with a Cloudflare API token
- **Certificate files you already have:** `sudo aftab tls --cert FULLCHAIN.pem --key KEY.pem`

If your domain points straight at the server (not through a CDN proxy), you can put it in client configs too, so they keep working if the IP ever changes. The installer does not ask about it: tick **Use the domain in client configs too** in the panel, or add `--endpoint` (`sudo aftab ssl domain --endpoint vpn.example.com`), or install with `AFTAB_SSL_ENDPOINT=yes`.

---

## Other ways to install

### Docker

The same signed release, beside the host installer. The server does not compile the image. A bad signature installs nothing.

```bash
sudo docker run -d --name aftab --restart unless-stopped \
  --network host --pid host \
  --cap-add NET_ADMIN --cap-add NET_RAW \
  --device /dev/net/tun \
  -v aftab:/var/lib/aftab \
  -e AFTAB_ACCEPT_EULA=1 \
  ghcr.io/am1r1f/aftabwg:1.1.1
```

`--network host` is required: the panel creates WireGuard interfaces on the machine. The volume `aftab` is the panel, including its secrets key. Updating is pulling a new image and starting a new container with that volume. Use an available image tag in place of the example `1.1.1`. If the image is unavailable, use the host installer on a fresh server. `docker logs aftab` shows the address and the password on the first start.

### Cloud-init (set up a new server by itself)

Paste [cloud-init.yaml](cloud-init.yaml) into the "user data" box when you create the server at your cloud provider. A few minutes after it starts, the panel address, username and password are in `/root/aftab.json`. Any option from the table below can be set in that file.

### Move to a new server

1. On the old server, make a backup: `sudo aftab backup /root/aftab.db`, or **Backup → Download** in the panel (an encrypted `.enc` file).
2. Copy the file to the new server.
3. Install with it:

   ```bash
   sudo AFTAB_RESTORE=/root/aftab.db \
     bash -c "$(curl -fsSL https://raw.githubusercontent.com/am1r1F/aftabWG/main/install.sh)"
   ```

   - An encrypted `.enc` backup also needs `AFTAB_RESTORE_PASSWORD='…'` (the old admin password).
   - The backup is at a web address? Use `AFTAB_RESTORE_URL=https://…` instead.

Clients, keys, plans, resellers and settings all come along, including the key that protects the panel's secrets (bot tokens, two-factor secrets). Sign in with the **old** admin account.

Clients keep working when they reach the new server at the same address: if their configs name a domain, point it at the new server. Otherwise set `AFTAB_PUBLIC_HOST` and they import their link again. HTTPS certificates stay behind: you are asked to set them up again.

<details>
<summary><b>Install options for scripts and automation</b> (first install only)</summary>

<br>

Put these before `bash`:

```bash
sudo AFTAB_USERNAME=admin AFTAB_PASSWORD='…' AFTAB_PORT=2053 AFTAB_PATH=/secret/ \
  AFTAB_PUBLIC_HOST=vpn.example.com AFTAB_BRAND="Example VPN" \
  bash -c "$(curl -fsSL https://raw.githubusercontent.com/am1r1F/aftabWG/main/install.sh)"
```

| Variable                                                       | Meaning                                                                                           |
| -------------------------------------------------------------- | ------------------------------------------------------------------------------------------------- |
| `AFTAB_ACCEPT_EULA=1`                                          | accept the [licence](EULA.md) without being asked (needed when nobody is typing)                  |
| `AFTAB_USERNAME`, `AFTAB_PASSWORD`                             | admin sign-in (random if not given)                                                               |
| `AFTAB_PORT`, `AFTAB_PATH`                                     | panel port and secret path (random if not given)                                                  |
| `AFTAB_WG_PORT`                                                | UDP port of the default inbound (else a free port from 40000–59999)                               |
| `AFTAB_KIND=awg` / `wg`                                        | default inbound protocol (AmneziaWG unless set to `wg`; `AFTAB_SMALL=1` forces `wg`)              |
| `AFTAB_NO_INBOUND=1`                                           | do not create the default inbound and its client                                                  |
| `AFTAB_PUBLIC_HOST`                                            | address put in client configs (an IP or a domain)                                                 |
| `AFTAB_BRAND`                                                  | your brand name in the panel and on share pages                                                   |
| `AFTAB_DOMAIN`                                                 | get a certificate for this domain without asking                                                  |
| `AFTAB_SSL=ip` / `AFTAB_SSL=none`                              | IP certificate / no HTTPS, without asking                                                         |
| `AFTAB_SSL_EMAIL`                                              | e-mail address for Let's Encrypt                                                                  |
| `AFTAB_SMALL=1`                                                | skip Tor, AmneziaWG and pinned components (install later with `aftab extras install`)             |
| `AFTAB_AWG=1`                                                  | obsolete: full install already runs AmneziaWG (kept for old scripts)                              |
| `AFTAB_YES=1`                                                  | do not ask questions (for example the server-in-Iran one)                                         |
| `AFTAB_VERSION=v1.0.0`                                         | install this version instead of the latest (or `sudo bash install.sh v1.0.0`)                     |
| `AFTAB_SOURCE`                                                 | install from a release file already on the server                                                 |
| `AFTAB_MIRROR`                                                 | download from an https:// mirror instead of GitHub (remembered for updates)                       |
| `AFTAB_RESULT=/root/aftab.json`                                | write the result (address, username, password, share address) to this file, readable by root only |
| `AFTAB_RESTORE`, `AFTAB_RESTORE_URL`, `AFTAB_RESTORE_PASSWORD` | install from a backup ([above](#move-to-a-new-server))                                            |
| `AFTAB_RESTORE_LOSE_SECRETS=1`                                 | restore a copy of aftab.db made by hand all the same, giving up its secrets                       |

</details>

<details>
<summary><b>The server cannot reach GitHub</b></summary>

<br>

Download these files from [Releases](https://github.com/am1r1F/aftabWG/releases) on another computer: `install.sh`, `aftab-X.Y.Z-linux-amd64.tar.gz` (or `-arm64`, `-armv7`), `SHA256SUMS` and `SHA256SUMS.minisig`. Copy them into one folder on the server and run:

```bash
sudo AFTAB_SOURCE=/root/aftab-X.Y.Z-linux-amd64.tar.gz bash install.sh
```

Or point `AFTAB_MIRROR` at an https:// mirror.

</details>

---

## What you get

|                              |                                                                                                                                                               |
| ---------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **One command**              | Install in minutes. Nothing to configure, nothing compiled on your server.                                                                                    |
| **Clients made easy**        | Pick the traffic and the days, then share a link or a QR code. Each person gets a page with usage, QR codes and config files.                   |
| **A bridge in Iran**        | Optional. Run the panel abroad and add one-line bridges inside Iran. Every few minutes AFTAB tests each connection from Iran, so clients see which one works right now. |
| **No WireGuard fingerprint** | With AmneziaWG the traffic carries no WireGuard signature on the wire, next to the speed of kernel WireGuard.                                                 |
| **Run a business**           | Plans and renewals, resellers with credit or traffic pools and their own branding, a Telegram shop with card receipts, crypto, trials and discount codes.     |
| **Smart routing**            | Iranian sites skip the VPN. Rules by country, domain list or port. Exits with automatic failover, Cloudflare WARP, SOCKS5, Tor, Psiphon, or any WireGuard `.conf` as an exit. |
| **Made for people**          | Persian and English, right to left, the Solar Hijri calendar, dark and light, designed for phones.                                                            |

What's new in each version: [WHATSNEW.md](WHATSNEW.md). For your own scripts and bots: the [API page in the AFTAB manual](https://wg.aftabsoft.ltd/manual/en/reference/api/).

---

## After installing

1. Open the panel and sign in. The **checklist on the Overview** walks you through the rest.
2. **Add more clients:** Clients → Add client. Pick the traffic and the days, then share the link or QR code.
3. **Selling, resellers, bridges, routing and Telegram** are hidden at first, so the panel stays simple for you, family and friends. Turn them on in **Settings → Panel → Selling and operator tools**.
4. **Alerts and daily backups in Telegram:** Settings → Integrations → Telegram (after step 3).
5. **Keep a backup off the server.** Telegram sends the daily backup for you, or download it from **Backup**.
6. **Think about a domain name.** Client links that use the server's IP address go with the server if it is ever moved or blocked. The Overview warns you about this. With a domain name (Settings → Panel), you can point it at the next server and nobody has to change anything.

### Everyday commands

Run these on the server. Type `sudo aftab` alone for a menu.

```bash
sudo aftab info           # the panel address and username
sudo aftab status         # is the panel running?
sudo aftab restart        # restart the panel (VPN connections stay up)
sudo aftab log            # follow the panel's log
sudo aftab update         # update to the latest version
sudo aftab rollback       # go back to the version before the last update
sudo aftab reset-admin    # a new random admin password (if you lost it)
sudo aftab backup         # save your data to a dated file
sudo aftab uninstall      # remove AFTAB (asks first, can keep your data)
```

**Updating:** use **Settings → Updates** in the panel, or `sudo aftab update`. Both check the release's signature, keep the previous version and a copy of your data for 7 days, and go back by themselves if the new version does not answer within a minute. Only the panel restarts, so VPN connections stay up. An update also fetches the programs the new panel needs, and keeps the previous file until the new one is stored.

---

## Users in Iran: add a bridge

The easy setup: keep the panel on a server **outside** Iran, and put a small **bridge** on a server **inside** Iran. Your clients connect to the bridge, and the bridge passes the traffic on to the panel.

1. In the panel: **Bridges → Add bridge**.
2. Run the command it shows on your Iranian server, with `sudo` in front.
3. Give the inbound to that bridge.

The command downloads a small program from **your panel** (nothing is fetched from GitHub) and checks it against the SHA-256 written in the command. Bridges (and exit servers) join only a panel on HTTPS: without it, the Bridges page says how to turn it on (a free certificate for the panel's domain or its IP).

If the Iranian server's provider has a firewall, open the inbounds' UDP ports on it. A bridge in **TLS tunnel** mode reaches the panel over TCP: open that port (443 unless changed; the Bridges page shows it) on the panel's server. AFTAB opens it in ufw or firewalld itself.

Run the installer on a server in Iran by mistake? It notices, explains this before installing anything, and stops if you answer **n**.

### Exit servers (two-hop)

An **exit server** is a second server that websites see instead of your panel. In the panel: **Outbounds → Add outbound**, then run the command it shows on that server with `sudo` in front. Open the outbound's UDP port in the provider's firewall.

---

## What it looks like

| Clients                                  | Plans                                | On a phone                                                | A client's share page                              |
| ---------------------------------------- | ------------------------------------ | --------------------------------------------------------- | -------------------------------------------------- |
| ![Clients](docs/screenshots/clients.png) | ![Plans](docs/screenshots/plans.png) | ![The Overview on a phone](docs/screenshots/phone-en.png) | ![A share page](docs/screenshots/subscription.png) |

---

## For advanced users

<details>
<summary><b>All commands</b></summary>

<br>

On the panel's server. `sudo aftab help COMMAND` shows a command's options.

```bash
sudo aftab                    # a menu of the commands below
sudo aftab start | stop | restart | status | log
sudo aftab info               # panel address and username (--json for scripts)
sudo aftab port 2053          # change the panel's port
sudo aftab path random        # a new secret path
sudo aftab ssl                # HTTPS: domain NAME | cloudflare NAME | ip | status | renew | remove
sudo aftab tls                # your own certificate files (--cert, --key; --off for plain HTTP)
sudo aftab reset-admin        # new random admin sign-in (--clear-2fa also turns off two-factor)
sudo aftab 2fa-off            # turn off two-factor sign-in (a lost authenticator)
sudo aftab unban [IP]         # unblock addresses banned by the login guard
sudo aftab compromised        # replace every secret a copy of the database holds (--nodes, --warp; signs everyone out)
sudo aftab awg install        # install AmneziaWG (kernel module and tools); also: aftab awg status
sudo aftab extras install     # Tor, AmneziaWG, and pinned components (what the installer runs unless AFTAB_SMALL=1)
sudo aftab component          # programs the panel hands to bridges (status; add NAME FILE)
sudo aftab apply              # re-apply interfaces, routes and firewall now
sudo aftab down               # stop all VPN traffic (removes interfaces and rules)
sudo aftab backup [FILE]      # save the database (a dated file in root's home folder if no name is given)
sudo aftab restore FILE       # put a saved database back, with the panel stopped (the replaced one is kept beside it)
sudo aftab restore --lose-secrets FILE   # the same for a copy of aftab.db made by hand: its secrets no key here opens are given up
sudo aftab decrypt-backup F   # open an encrypted backup (*.enc) with the admin password it was made with
sudo aftab factory-reset      # delete everything except the admin sign-in and the panel address (back up first)
sudo aftab update [vX.Y.Z]    # update to the latest (or the given) release
sudo aftab rollback [-y]      # go back to the version before the last update (and its database, if the update changed it)
sudo aftab health [--wait S]  # is the panel up and answering (exit status 0 when it is)
sudo aftab uninstall          # remove AFTAB (asks first; can keep the database)
sudo aftab version
```

Stopping the panel does not stop the VPN. Use `sudo aftab down` for that.

**A panel without GitHub access** can be given the bridge programs by hand (download them from Releases on another computer):
`sudo aftab component add amneziawg-go ./amneziawg-go-linux-amd64`, or `sudo aftab component add wstunnel ./wstunnel-linux-amd64` (wstunnel's official `.tar.gz` works too).

**Remove a bridge or an exit server.** "Remove" in the panel does it by itself: the server takes down its tunnel and removes the program. By hand, on a bridge:

```bash
sudo /usr/local/lib/aftab-bridge/aftab-bridge status
sudo /usr/local/lib/aftab-bridge/aftab-bridge uninstall
```

and on an exit server that joined the panel (HTTPS panels):

```bash
sudo /usr/local/lib/aftab-exit/aftab-exit status --role exit
sudo /usr/local/lib/aftab-exit/aftab-exit uninstall --role exit
```

For an exit set up with the one-shot command, the outbound's **Install command** window in the panel has the removal command under **Uninstall command**.

</details>

<details>
<summary><b>Where the files are</b></summary>

<br>

| Path                                                          | What                                                                                                                                                                                                                                                                                                    |
| ------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `/usr/local/bin/aftab`                                        | the program and the `aftab` command (replaced on update)                                                                                                                                                                                                                                                |
| `/etc/aftab/aftab.db`                                         | all settings, inbounds, clients and keys (SQLite; back it up with `aftab backup`: a copy of this file alone carries no secrets key)                                                                                                                                                                     |
| `/etc/aftab/secrets.key`                                      | the key that protects the database's secrets: bot tokens, two-factor secrets, signing keys, WARP and SOCKS5 logins. Only the panel's user can read it. Backups carry a copy; without it those secrets cannot be opened (enter the tokens again; `sudo aftab reset-admin --clear-2fa` clears two-factor) |
| `/etc/aftab/backups/`                                         | automatic daily copies of the database. Copy them off the server too. Each carries the secrets key, so keep them (and the backups you send out) encrypted: Overview → Backup                                                                                                                            |
| `/etc/aftab/rollback/`, `/usr/local/bin/aftab.previous`       | the way back from the last update (kept 7 days)                                                                                                                                                                                                                                                         |
| `/etc/aftab/ssl/`                                             | the panel's certificates (issued and renewed by the panel)                                                                                                                                                                                                                                              |
| `/etc/aftab/crash/`                                           | reports of the panel stopping without warning; nothing leaves the server                                                                                                                                                                                                                                |
| `/etc/systemd/system/aftab.service`                           | the panel's service                                                                                                                                                                                                                                                                                     |
| bridge: `/usr/local/lib/aftab-bridge/`, `/etc/aftab-bridge/`  | the bridge program (`aftab-bridge.service`) and its settings                                                                                                                                                                                                                                            |
| exit server: `/usr/local/lib/aftab-exit/`, `/etc/aftab-exit/` | the program of a managed exit (`aftab-exit.service`) and its settings                                                                                                                                                                                                                                   |
| exit server: `/etc/wireguard/aftabe<port>.conf`               | the exit tunnel (`wg-quick@aftabe<port>`)                                                                                                                                                                                                                                                               |

Interfaces are named `aftabN` (inbounds) and `aftabxN` (outbounds); exit tunnels use 10.254.0.0/16. AFTAB never touches network interfaces it did not create.

</details>

<details>
<summary><b>Security: who runs what</b></summary>

<br>

On a server with systemd, the installer makes two users that cannot log in. `aftab-panel` runs the panel and the DNS resolver with only three network permissions (`CAP_NET_ADMIN`, `CAP_NET_RAW`, `CAP_NET_BIND_SERVICE`) inside a systemd sandbox, and owns `/etc/aftab`. `aftab` runs wstunnel and hev-socks5-tunnel, which cannot read the database.

The few jobs that need root (kernel tuning, loading kernel modules, opening ports in ufw or firewalld, installing updates, AmneziaWG, Tor and Psiphon) go to `aftab-helper.service`, which does only those, with arguments it checks itself. The TLS service stays root.

The panel never runs as root. On a server where it cannot run this way (`iptables-legacy`, the two users or `setpriv` missing, or a certificate or key that `aftab-panel` cannot read) the installer stops before it changes anything and prints the fix in one line (for a certificate: `sudo chgrp aftab-panel FILE && sudo chmod g+r FILE`); run it, then the installer again. An update stops the same way when the server changed since.

</details>

---

## License

AFTAB is proprietary software, free to install and use under the [End User License Agreement](EULA.md). Releases are compiled; the source code is not published. Bundled third-party components and their licenses are listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

<div align="center">

<br>

**⭐ If AFTAB helped you, a star on [GitHub](https://github.com/am1r1F/aftabWG) means a lot, and it helps others find it.**

[Back to the top](#aftab)

</div>
