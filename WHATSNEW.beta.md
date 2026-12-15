# What's new in AFTAB

## 1.1.2 — 2026-12-16

Improvements and fixes.

- An account only sees the clients and the network it was given
- A failed restore puts the previous database back
- A restore names clients and accounts the file does not have
- Backups kept on the server are sealed when encryption is on
- The database file is as secret as the secrets key
- A failed check refuses to delete an exit or a server that may still be in use
- The beta channel shows the changes in that version

## 1.1.1 — 2026-12-15

Improvements and fixes.

- Shop settings are on the Settings page
- Docker is a second way to install
- The aftab command says what each command will do
- A panel update fetches the programs it needs

## 1.1.0 — 2026-12-15

Improvements and fixes. Versions before 1.1.0 are deprecated.

- Improvements on the subscription page
- Fixes for restore
- Enhancements in installation
- Clearer loading and manual pages
- Bug fixes and improvements to the update
- Scanning a QR code in AmneziaVPN imports the connection
- A long split list still fits one code
- The subscription page can measure speed
- Sharing a client hands out their subscription link

## 1.0.4 — 2026-12-09

Improvements and fixes.

- Improvements in the UI of modals
- The subscription page is easier for clients
- Fixes for bugs in routing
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
