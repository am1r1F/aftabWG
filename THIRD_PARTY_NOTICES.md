# Third-party notices

AFTAB itself is proprietary software, licensed under the [End User License Agreement](EULA.md). This
file lists third-party material that is bundled with it or that it runs. Their licenses apply to those
components, not to AFTAB.

## Bundled

| Component | Files | License |
|-----------|-------|---------|
| Vazirmatn font (Arabic-script subset), © 2015 The Vazirmatn Project Authors | `ui/public/fonts/vazirmatn-arabic.woff2` | SIL Open Font License 1.1, see [`ui/public/fonts/OFL.txt`](ui/public/fonts/OFL.txt) |

The OFL allows commercial use and redistribution with software, provided the license text stays with
the font and the font is not sold on its own.

### In the programs (`aftab`, `aftab-node`)

They are built with Go and contain, compiled in:

| Component | License |
|-----------|---------|
| The Go standard library and runtime, `golang.org/x/crypto`, `golang.org/x/net`, `golang.org/x/sys`, `golang.org/x/text` | BSD-3-Clause |
| `modernc.org/sqlite`, `modernc.org/libc`, `modernc.org/mathutil`, `modernc.org/memory` (SQLite translated to Go) | BSD-3-Clause; SQLite itself is public domain |
| `rsc.io/qr`, `github.com/google/uuid`, `github.com/remyoudompheng/bigfft` | BSD-3-Clause |
| `github.com/dustin/go-humanize`, `github.com/mattn/go-isatty`, `github.com/ncruces/go-strftime` | MIT |
| Svelte runtime (in the panel's pages) | MIT |
| Tailwind CSS base styles (in the panel's pages) | MIT |

### Distributed for bridges

| Component | Files | License |
|-----------|-------|---------|
| amneziawg-go, © Amnezia VPN and WireGuard LLC | `amneziawg-go-linux-amd64`, `-arm64`, `-armv7` (release assets, built unmodified from the pinned tag) | MIT |
| wstunnel, © 2016-2024 Erèbe - Romain Gerard | `wstunnel-linux-amd64`, `-arm64`, `-armv7` (the program from its official release archives, unmodified; run on the panel's server and on bridges for the TLS tunnel) | BSD-3-Clause |
| hev-socks5-tunnel, © 2022 hev | `hev-socks5-tunnel-linux-amd64`, `-arm64`, `-armv7` (its official static builds, unmodified; run on the panel's server for SOCKS5 and Tor exits) | MIT |

wstunnel's license (BSD-3-Clause) requires its copyright notice, conditions and disclaimer to be kept
with copies of the program: they are in the `LICENSE` file of its release archives and at
<https://github.com/erebe/wstunnel/blob/main/LICENSE>, and are published next to the program in the
components release. The same holds for hev-socks5-tunnel's MIT notice (<https://github.com/heiher/hev-socks5-tunnel/blob/main/LICENSE>),
published next to it as `hev-socks5-tunnel-LICENSE.txt`.

## Used at runtime (installed from the operating system, not bundled)

AFTAB runs these as separate programs. It does not link to or include their code.

| Program | License |
|---------|---------|
| wireguard-tools (`wg`, `wg-quick`) and the Linux kernel WireGuard module | GPL-2.0 |
| nftables, iproute2, iptables | GPL-2.0 |
| qrencode | LGPL-2.1 |
| curl | curl license (MIT-style) |
| AmneziaWG (installed with a normal panel install via `aftab extras`, skippable with `AFTAB_SMALL=1`): kernel module and amneziawg-tools (`awg`), from Amnezia's package archive | GPL-2.0 |
| amneziawg-go (userspace daemon; fetched as a pinned component, used when the kernel module is not) | MIT |
| Tor (installed with a normal panel install via `aftab extras`, skippable with `AFTAB_SMALL=1`; for the Tor exit), from the operating system's packages | BSD-3-Clause |

## Trademarks

"WireGuard" is a registered trademark of Jason A. Donenfeld. AFTAB is not affiliated with or endorsed
by the WireGuard project. When you rebrand your panel (brand name setting), do not use "WireGuard" in your product's name. Saying
that it is compatible with or uses WireGuard is fine. The same applies to "AmneziaWG" and "Amnezia",
which belong to the Amnezia project; AFTAB is not affiliated with or endorsed by it.
