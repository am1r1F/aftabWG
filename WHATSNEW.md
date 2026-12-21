# What's new in AFTAB

## 1.2.1 — 2026-12-21

You can now preview a plan, choose connections and set limits before creating a client.

### New features

- Use Create another to keep the same plan and inbounds for a new client
- Open a private HTTPS site through an imported WireGuard exit even when its DNS server does not answer

### Bugs fixed

- If a split tunnel connects but websites do not load, download and reimport your WireGuard or AmneziaWG profiles after updating
- If the one-line installer stopped with a `BASH_SOURCE` error, run it again without removing your installation

### Enhancements and improvements

- Search inbounds by name, protocol or port and keep your choices if a client name is taken
- Switches stay beside their labels, even on phones

## 1.2.0 — 2026-12-20

You can now see the price after discounts and how much credit you’ll have left before adding a client.

### New features

- Use a WireGuard exit’s DNS for private sites that match a domain rule. For an existing exit, paste the profile again with its DNS line
- Choose your shop’s currency and manage credit sales in Settings
- Preview which clients and accounts you’d lose before restoring a backup
- Download server tools without updating the panel

### Bugs fixed

- On phones, the Add button stays in its corner as you change pages
- If you lose your connection while adding a client, you can retry the same form without being charged twice
- The shop now uses the correct plan price for both purchases and renewals
- Admins with limited access now see only the clients and network details they’re allowed to view
- The original lock icon now has a transparent background in browser tabs and on your home screen

### Enhancements and improvements

- Connections appear in the same order when you share them and when clients open their subscription page
- On your phone, swipe down to close the QR list or copy a key as text if it’s too long for a QR code
- If your script lists more than 100 clients, check the API guide and update it to read every page

## 1.1.7 — 2026-12-19

You can now download server tools from Settings and see how much credit a new client will use before you confirm.

### New features

- Download the tools for your server without updating the panel
- Choose the shop currency and turn credit sales on or off separately

### Bugs fixed

- After a factory reset, new exits no longer inherit the health status of deleted exits
- If the connection drops while you add a client, retry the same form without paying twice
- New traffic history entries now count usage at the same rate as the client’s quota
- The shop bot now uses the price in Plans for both purchases and renewals
- Changing a listening port leaves firewall rules you added yourself in place

### Enhancements and improvements

- See the discounted price and remaining credit before adding a client
- If a refresh fails, keep the current page open and retry just the part that failed
- If your script uses `GET clients`, follow `more` and pass the last client ID as `before` to read beyond the newest 100 clients
- Read CPU, memory and disk usage at a glance on Overview

## 1.1.6 — 2026-12-18

Share and Details now show the same connections in the same order as the subscription page.

### Bugs fixed

- If copying fails, you can select the subscription link and copy it yourself
- If the list of connections fails to load, press Retry in Share or Details
- Settings shows newly available tabs as soon as you turn on selling and operator tools

### Enhancements and improvements

- Copy a key as text when it is too long for a QR code
- Check which inbound is down and open it from the client’s connection check
- Review your selection before deleting several clients
- On phones, filters and Settings tabs wrap onto another line

## 1.1.5 — 2026-12-17

The subscription page makes it easier to copy a key and see when a download fails.

### Bugs fixed

- A disabled inbound no longer gives out its config file or QR code
- If copying a key or downloading the ZIP fails, the page explains how to retry
- An empty device name no longer takes a slot, and you can retry after a lost connection

### Enhancements and improvements

- On phones, QR codes open in a bottom sheet. Drag the handle down to close it
- The Persian page labels direct and fleet connections in Persian
- Today’s upload matches the chart legend, and paused connections appear as warnings

## 1.1.4 — 2026-12-16

The Persian panel now uses one name for the subscription page.

### Enhancements and improvements

- Look for «اشتراک» in the setup checklist, Settings and announcements
- The subscription page lists checksums for FlClash 0.9.6 and Clash Verge 2.6.0

## 1.1.3 — 2026-12-16

A speed test can finish, and the menu keeps a command's output apart from the next menu.

### Bugs fixed

- The speed test finishes against Cloudflare's download

### Enhancements and improvements

- The aftab menu draws a line between a choice's output and the next menu
- What's new shows each version's sections

## 1.1.2 — 2026-12-16

Accounts, restore, and backups.

### Bugs fixed

- An account only sees the clients and the network it was given
- A failed restore puts the previous database back
- A failed check refuses to delete an exit or a server that may still be in use
- The beta channel shows the changes in that version

### Enhancements and improvements

- A restore names clients and accounts the file does not have
- Backups kept on the server are sealed when encryption is on
- The database file is as secret as the secrets key

## 1.1.1 — 2026-12-15

Docker, the shop, and the command.

### New features

- Docker is a second way to install

### Enhancements and improvements

- Shop settings are on the Settings page
- The aftab command says what each command will do
- A panel update fetches the programs it needs

## 1.1.0 — 2026-12-15

Versions before 1.1.0 are deprecated.

### New features

- Scanning a QR code in AmneziaVPN imports the connection
- The subscription page can measure speed
- Sharing a client hands out their subscription link

### Bugs fixed

- Fixes for restore
- Bug fixes and improvements to the update
- A long split list still fits one code

### Enhancements and improvements

- Improvements on the subscription page
- Enhancements in installation
- Clearer loading and manual pages

## 1.0.4 — 2026-12-09

Modals, the subscription page, and install.

### Bugs fixed

- Fixes for bugs in routing

### Enhancements and improvements

- Improvements in the UI of modals
- The subscription page is easier for clients
- Enhancements in the installation flow

## 1.0.3 — 2026-12-04

Bug fixes and improvements.

## 1.0.0 — 2026-12-04

AFTAB is a panel for running your own VPN service on WireGuard and AmneziaWG, from one server to many. Add an inbound, give your users a link
or a QR code, and the panel keeps their traffic, quotas and end dates in order.

- Clients with plans, traffic quotas, end dates and device limits, and subscription links that work in the common VPN apps
- AmneziaWG for networks that block plain WireGuard
- Bridges inside Iran, so users connect to a domestic address even when international traffic is filtered
- Exits, WARP, SOCKS5 proxies, Tor and Psiphon, with routing rules by domain, country or address
- More servers run from the same panel, each with inbounds of its own
- Resellers with credit or traffic, a Telegram shop, and Telegram notices for your users
- English and Persian, light and dark, on a computer or a phone
- Signed releases, two-factor and passkey sign-in, encrypted backups and an activity log that shows any change made to it

It installs with one command and keeps itself up to date from signed releases.
