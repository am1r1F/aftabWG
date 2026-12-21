#!/usr/bin/env bash
# AFTAB installer / updater (the Go release).
#
#   bash -c "$(curl -fsSL https://raw.githubusercontent.com/am1r1F/aftabWG/main/install.sh)"
#   (prefix with sudo when not root; append  _ v1.0.0  to pin a release)
#
# Installs the release for this server's CPU (amd64, arm64, armv7; one static binary). The release's
# SHA256SUMS must carry a valid signature from one of the keys below, and the archive must match it.
# Systems (each runs systemd, which runs the panel's services): Debian 12+, Ubuntu 22.04+,
# RHEL / Rocky / Alma / Oracle 9+, Fedora.
#
# Optional environment (first install only):
#   AFTAB_ACCEPT_EULA=1               accept the licence without being asked (unattended installs)
#   AFTAB_USERNAME / AFTAB_PASSWORD   owner's credentials (random if unset)
#   AFTAB_PORT / AFTAB_PATH           panel port and secret path (random if unset)
#   AFTAB_WG_PORT                     UDP port of the default inbound (else a free port in 40000–59999)
#   AFTAB_KIND=awg|wg                 default inbound protocol (AmneziaWG unless set to wg)
#   AFTAB_PUBLIC_HOST                 address clients connect to (detected)
#   AFTAB_NO_INBOUND=1                no default inbound (and no default client in it)
#   AFTAB_BRAND="My VPN"              name in the panel and on subscription pages
#   AFTAB_SMALL=1                     skip Tor, AmneziaWG and pinned components (wstunnel, hev, …)
#   AFTAB_AWG=1                       obsolete: full install already runs AmneziaWG (kept for old scripts)
#   AFTAB_RESULT=/root/aftab.json     the result (address, username, password) for automation, mode 600
#   AFTAB_RESTORE=/root/aftab.db      move from another server: its backup (aftab backup, or a download from the
#                                     panel; *.enc with AFTAB_RESTORE_PASSWORD) instead of a new panel
#   AFTAB_RESTORE_URL=https://…       the same, downloaded first (cloud-init on the new server; https only)
#   AFTAB_RESTORE_LOSE_SECRETS=1      restore a copy of aftab.db made by hand all the same, its secrets no key here opens given up
# HTTPS (asked when none is set): AFTAB_DOMAIN=vpn.example.com | AFTAB_SSL=ip|domain|none, AFTAB_SSL_EMAIL
#   AFTAB_SSL_ENDPOINT=yes            with a domain cert, also put the domain in client configs (aftab ssl --endpoint)
# Source: AFTAB_SOURCE=/path/aftab-X.Y.Z-linux-ARCH.tar.gz (offline: with SHA256SUMS and SHA256SUMS.minisig
#         next to it), AFTAB_REPO=owner/repo, AFTAB_MIRROR=https://your-mirror/ (prefix for github.com URLs)
set -euo pipefail

# The release keys this installer trusts (minisign public keys; written by build/release.sh).
KEYS="RWT0fwnnC815WqFPLphuHOGPA18DEdgV6fcJRXzMSYcCNSkBQK69kfg+,RWSjx8rHds/5ygnIS6/tAl2Ciq2M11kDm++ZvNJ7Dja/qLUwxGviCCKl"
DEFAULT_REPO="am1r1F/aftabWG"  # the public repository (written by build/release.sh)
REF="${1:-${AFTAB_VERSION:-latest}}"
DATA=/etc/aftab
# The image keeps the panel, including secrets.key, on the volume. The host installer
# still uses /etc/aftab when AFTAB_DOCKER is unset.
if [[ "${AFTAB_DOCKER:-}" == 1 && -n "${AFTAB_DATA_DIR:-}" ]]; then
  DATA="$AFTAB_DATA_DIR"
fi
BIN=/usr/local/bin/aftab
TOOK=0    # 1 while the data directory is root's for an update (take_data .. give_data)
# $DATA belongs to the panel on an unprivileged install, and what it holds is the panel's to write, swapped for a link or a FIFO at any moment:
# .repo and .mirror are read with the panel's own rights (a link to a file of root's then reads nothing, where root would copy its first line
# back into a file the panel reads), for at most 5 s (a FIFO in a file's place), and only if they hold what they must. A check before the read
# would leave the moment between the two to the panel. (An install under systemd has setpriv: unprivileged_host.)
plain_setting() {  # $1: the file, $2: what its one line must look like
  local as=()
  [[ "$(stat -c %U "$DATA" 2>/dev/null)" == aftab-panel ]] && as=(setpriv --reuid=aftab-panel --regid=aftab-panel --clear-groups)
  grep -m1 -E "$2" < <(timeout 5 "${as[@]}" head -c 300 -- "$DATA/$1" 2>/dev/null) || true
}
REPO="${AFTAB_REPO:-$(plain_setting .repo '^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$')}"
REPO="${REPO:-$DEFAULT_REPO}"
MIRROR="${AFTAB_MIRROR:-$(plain_setting .mirror '^https://[^[:space:]]+$')}"

red() { printf '\033[31m%s\033[0m\n' "$*"; }
green() { printf '\033[32m%s\033[0m\n' "$*"; }
yellow() { printf '\033[33m%s\033[0m\n' "$*"; }
info() { printf '\033[36m==>\033[0m %s\n' "$*"; }
die() { red "Error: $*" >&2; exit 1; }

# A mirror only over HTTPS (D11): through a plain HTTP one anyone on the way could change what comes. A .mirror holding one is ignored above.
[[ -z "$MIRROR" || "$MIRROR" == https://* ]] || die "AFTAB_MIRROR must be an https:// address: anyone on the way could change what a plain http one serves"

# The Docker image runs this release. Replacing the binary inside the container would report an update
# that the next container from the same image would not be running. Nothing is written.
docker_refuse() {
  [[ "${AFTAB_DOCKER:-}" == 1 ]] || return 0
  die "AFTAB is running from a Docker image. Updating is pulling the new image (ghcr.io/am1r1f/aftabwg) and starting a new container with the same volume (/var/lib/aftab). Nothing was installed."
}

# Root and the system, only when this file is the program (the image sources it for the signature and the licence).
host_preflight() {
  docker_refuse
  [[ $(id -u) -eq 0 ]] || die "run as root: sudo bash -c \"\$(curl -fsSL https://raw.githubusercontent.com/${REPO}/main/install.sh)\""
  OS_ID="$( (. /etc/os-release 2>/dev/null && echo "${ID:-unknown}") || echo unknown)"
  OS_VER="$( (. /etc/os-release 2>/dev/null && echo "${VERSION_ID:-0}") || echo 0)"
  OS_LIKE="$( (. /etc/os-release 2>/dev/null && echo "${ID_LIKE:-}") || true)"
  case "$OS_ID" in
    debian) [[ "${OS_VER%%.*}" -ge 12 ]] 2>/dev/null || die "Debian $OS_VER is too old. Use Debian 12+ or Ubuntu 22.04+." ;;
    ubuntu) [[ "${OS_VER%%.*}" -ge 22 ]] 2>/dev/null || die "Ubuntu $OS_VER is too old. Use Ubuntu 22.04+ or Debian 12+." ;;
    alpine) die "Alpine is not supported: AFTAB runs its services under systemd. Use Debian 12+, Ubuntu 22.04+, RHEL / Rocky / Alma / Oracle 9+ or Fedora." ;;
    fedora) ;;
    *) if [[ "$OS_ID" =~ ^(rhel|rocky|almalinux|centos|ol)$ || " $OS_LIKE " == *" rhel "* ]]; then
         [[ "${OS_VER%%.*}" -ge 9 ]] 2>/dev/null || die "$OS_ID $OS_VER is too old. Use version 9 or newer."
       fi ;;
  esac
}

# apt_once runs one apt command. Callers share /run/aftab-apt.lock, so a second apt waits.
# A held lists lock is retried quietly. Apt exits 0 when an index could not be downloaded;
# that warning is retried twice, then printed once. A real error is printed once.
# Keep this function identical in internal/netplane/awg-setup.sh and internal/proxies/tor.go.
apt_once() {
  local lock=${AFTAB_APT_LOCK:-/run/aftab-apt.lock}
  local wait=${AFTAB_APT_WAIT:-300}
  local pause=${AFTAB_APT_PAUSE:-5}
  local tries=${AFTAB_APT_TRIES:-60}
  local dir i out rc=0
  dir=$(dirname "$lock")
  mkdir -p "$dir"
  exec {aptfd}>"$lock" || return 1
  if ! flock -w "$wait" "$aptfd"; then
    echo "apt is still busy" >&2
    exec {aptfd}>&-
    return 1
  fi
  for ((i = 1; i <= tries; i++)); do
    out=$("$@" 2>&1) && rc=0 || rc=$?
    # apt-get update exits 0 even when every index failed (a DNS or mirror blip).
    if [[ "$rc" -eq 0 && "$out" != *"Failed to fetch"* && "$out" != *"Some index files failed"* ]]; then
      exec {aptfd}>&-
      return 0
    fi
    if [[ "$rc" -eq 0 ]]; then
      rc=100
    fi
    if [[ "$out" == *"Could not get lock"* ]]; then
      sleep "$pause"
      continue
    fi
    if [[ "$out" == *"Failed to fetch"* || "$out" == *"Some index files failed"* ]]; then
      if [[ "$i" -lt 3 ]]; then
        sleep "$pause"
        continue
      fi
    fi
    if [[ "${AFTAB_APT_QUIET:-}" != 1 && -n "$out" ]]; then
      printf '%s\n' "$out" | grep -v -E 'REMAKE_INITRD|needrestart|Pending kernel upgrade|No containers need to be restarted|Services to be restarted' >&2 || true
    fi
    exec {aptfd}>&-
    return "$rc"
  done
  echo "the apt lists lock did not clear" >&2
  exec {aptfd}>&-
  return 1
}

install_packages() {
  info "Prerequisites"
  # openssl: checking the release signature (Ed25519 and BLAKE2b, OpenSSL 3).
  if command -v apt-get >/dev/null; then
    export DEBIAN_FRONTEND=noninteractive
    export NEEDRESTART_SUSPEND=1
    local apt=(apt-get -o DPkg::Lock::Timeout=300 -o Acquire::Retries=3)
    apt_once "${apt[@]}" update -qq || yellow "apt-get update reported errors; continuing with the existing package lists"
    local pkgs=(wireguard-tools nftables iproute2 curl ca-certificates openssl iputils-ping tar procps)
    apt_once "${apt[@]}" install -y -qq --no-install-recommends "${pkgs[@]}" || die "could not install: ${pkgs[*]}"
  elif command -v dnf >/dev/null; then
    local pkgs=(wireguard-tools nftables iproute openssl iputils tar procps-ng)
    command -v curl >/dev/null || pkgs+=(curl)  # curl-minimal (preinstalled) conflicts with the curl package
    dnf install -y -q --setopt=install_weak_deps=False "${pkgs[@]}" >/dev/null || die "could not install: ${pkgs[*]}"
  else
    die "unsupported distribution ($OS_ID). Supported: Debian, Ubuntu, the RHEL family, Fedora."
  fi
}

ARCH=""
check_requirements() {
  case "$(uname -m)" in
    x86_64|amd64) ARCH=amd64 ;;
    aarch64|arm64) ARCH=arm64 ;;
    armv7l|armv7*) ARCH=armv7 ;;
    *) die "no AFTAB release for this CPU ($(uname -m)); amd64, arm64 and armv7 are supported" ;;
  esac
  modprobe wireguard 2>/dev/null || true
  if ! ip link add aftab-probe type wireguard 2>/dev/null; then
    die "this kernel cannot create WireGuard interfaces. Use a KVM/Xen VPS (OpenVZ/LXC containers are not supported) with Linux 5.6+."
  fi
  ip link del aftab-probe 2>/dev/null || true
}

# The licence, before anything is installed. One sentence and the link. AFTAB_ACCEPT_EULA=1 (or a previous
# accept) skips the question. Anything other than "yes" stops, with nothing installed. A run with no
# terminal cannot answer, so it stops too.
accept_eula() {
  [[ "${AFTAB_ACCEPT_EULA:-}" == 1 || -f "$DATA/.eula-accepted" ]] && return 0
  [[ -t 0 ]] || die "accept the licence first: AFTAB_ACCEPT_EULA=1 (read it: https://github.com/${REPO}/blob/main/EULA.md)"
  local ans=""
  read -rp "A licence applies. Read it at https://github.com/${REPO}/blob/main/EULA.md and type yes to continue: " ans || true
  [[ "$ans" == yes ]] || die "the licence was not accepted; nothing was installed"
}

gh_url() { if [[ -n "$MIRROR" ]]; then printf '%s/%s' "${MIRROR%/}" "$1"; else printf '%s' "$1"; fi; }
fetch() { curl -fsSL --retry 3 --connect-timeout 15 "$(gh_url "$1")" -o "$2"; }

# minisign's format checked with openssl: the signature over the file's BLAKE2b-512, then the one over the
# signature and its trusted comment, with the key whose id the signature names.
verify_signature() {
  local file="$1" sigfile="$2" t key kid sigkid want_file got_file=""
  want_file="${file##*/}"
  # A minisign public key starts "RW"; the source copy still holds the placeholder (the build writes the keys).
  [[ "$KEYS" == RW* ]] || die "this installer has no release keys (a development copy); use the release's install.sh"
  t=$(mktemp -d)
  sed -n 2p "$sigfile" | base64 -d > "$t/sig" 2>/dev/null || { rm -rf "$t"; die "${sigfile##*/} is not a signature"; }
  [[ "$(head -c 2 "$t/sig")" == ED && $(wc -c < "$t/sig") -eq 74 ]] || { rm -rf "$t"; die "${sigfile##*/} is not a signature"; }
  sigkid=$(dd if="$t/sig" bs=1 skip=2 count=8 2>/dev/null | od -An -tx1 | tr -d ' \n')
  dd if="$t/sig" of="$t/sig.bin" bs=1 skip=10 count=64 2>/dev/null
  sed -n 3p "$sigfile" | sed 's/^trusted comment: //' | tr -d '\n' > "$t/trusted"
  sed -n 4p "$sigfile" | base64 -d > "$t/global.bin" 2>/dev/null || true
  got_file=$(sed -n 's/.*[[:space:]]file:\([^[:space:]]*\).*/\1/p' "$t/trusted" | head -1)
  for key in ${KEYS//,/ }; do
    printf '%s' "$key" | base64 -d > "$t/pk" 2>/dev/null || continue
    kid=$(dd if="$t/pk" bs=1 skip=2 count=8 2>/dev/null | od -An -tx1 | tr -d ' \n')
    [[ "$kid" == "$sigkid" ]] || continue
    { printf '\x30\x2a\x30\x05\x06\x03\x2b\x65\x70\x03\x21\x00'; dd if="$t/pk" bs=1 skip=10 count=32 2>/dev/null; } > "$t/pk.der"
    openssl pkey -pubin -inform DER -in "$t/pk.der" -out "$t/pk.pem" 2>/dev/null || break
    openssl dgst -blake2b512 -binary "$file" > "$t/hash"
    cat "$t/sig.bin" "$t/trusted" > "$t/global.msg"
    if openssl pkeyutl -verify -pubin -inkey "$t/pk.pem" -rawin -in "$t/hash" -sigfile "$t/sig.bin" >/dev/null 2>&1 \
       && openssl pkeyutl -verify -pubin -inkey "$t/pk.pem" -rawin -in "$t/global.msg" -sigfile "$t/global.bin" >/dev/null 2>&1; then
      if [[ -n "$got_file" && "$got_file" != "$want_file" ]]; then
        rm -rf "$t"
        die "${sigfile##*/} was signed for $got_file, not $want_file"
      fi
      rm -rf "$t"
      return 0
    fi
    rm -rf "$t"
    die "the release signature does not match: the files were changed after release (try another mirror)"
  done
  rm -rf "$t"
  die "${want_file} is signed with a key this installer does not trust"
}

# The release archive for this CPU into $1: downloaded (checked), or AFTAB_SOURCE (checked when its SHA256SUMS
# and signature are next to it; an update started by a root panel was checked by the panel already: that holds only while the updates directory is
# root's, never when an unprivileged panel owns it).
STAGE=""
fetch_release() {
  local dest="$1" version asset dir
  if [[ -n "${AFTAB_SOURCE:-}" ]]; then
    asset="${AFTAB_SOURCE##*/}"
    dir="$(cd "$(dirname "$AFTAB_SOURCE")" && pwd)"
    if [[ -f "$dir/SHA256SUMS" && -f "$dir/SHA256SUMS.minisig" ]]; then
      verify_signature "$dir/SHA256SUMS" "$dir/SHA256SUMS.minisig"
      (cd "$dir" && grep -E "  ${asset//./\\.}\$" SHA256SUMS | sha256sum -c --quiet -) || die "$asset does not match the release checksums"
    elif [[ "${AFTAB_SOURCE#"$DATA/updates/"}" == "$AFTAB_SOURCE" || "$(stat -c %u "$DATA/updates" 2>/dev/null)" != 0 ]]; then
      yellow "$asset: no SHA256SUMS and SHA256SUMS.minisig next to it, so it cannot be checked"
      [[ "${AFTAB_UNCHECKED_OK:-}" == 1 ]] || die "put the release's SHA256SUMS and SHA256SUMS.minisig next to it (or AFTAB_UNCHECKED_OK=1 at your own risk)"
    fi
    tar -xzf "$AFTAB_SOURCE" -C "$dest" --strip-components=1
    return
  fi
  if [[ "$REF" == latest || "$REF" == main ]]; then
    fetch "https://raw.githubusercontent.com/${REPO}/main/latest.json" "$dest/latest.json" || die "cannot reach ${REPO} (offline: AFTAB_SOURCE=/path/aftab-X.Y.Z-linux-${ARCH}.tar.gz)"
    fetch "https://raw.githubusercontent.com/${REPO}/main/latest.json.minisig" "$dest/latest.json.minisig" || die "latest.json.minisig missing from ${REPO}: cannot verify published release"
    verify_signature "$dest/latest.json" "$dest/latest.json.minisig"
    local helper_dir="${AFTAB_HELPER_DIR:-/var/lib/aftab-helper}"
    local ts_file="$helper_dir/latest.ts" ts prev=""
    ts=$(sed -n 's/^trusted comment: //p' "$dest/latest.json.minisig" | sed -n 's/.*timestamp:\([0-9][0-9]*\).*/\1/p' | head -1)
    if [[ -f "$ts_file" && ! -L "$ts_file" ]]; then
      prev=$(tr -dc '0-9' < "$ts_file" || true)
      if [[ -n "$prev" && -n "$ts" && "$ts" -lt "$prev" ]]; then
        die "latest.json is older than the last trusted one (replay refused)"
      fi
    fi
    if [[ -n "$ts" && ! -L "$helper_dir" ]] && (( ts > ${prev:-0} )); then
      mkdir -p "$helper_dir" && chmod 755 "$helper_dir"
      ( umask 022; printf '%s\n' "$ts" > "$ts_file.tmp" && mv -f "$ts_file.tmp" "$ts_file" )
    fi
    local published
    published=$(tr -d '\n' < "$dest/latest.json")
    rm -f "$dest/latest.json" "$dest/latest.json.minisig"
    version=$(sed -n 's/.*"version" *: *"\([0-9][0-9.]*\)".*/\1/p' <<<"$published")
    [[ -n "$version" ]] || die "no published version found"
    # A release its publisher stopped (build/publish.sh halt) is not installed, as no panel takes it either (F5.3). One named is.
    [[ "$published" =~ \"halt\"[[:space:]]*:[[:space:]]*true ]] \
      && die "AFTAB $version was stopped by its publisher: nothing was installed. Wait for the next release, or name one to install: AFTAB_VERSION=vX.Y.Z (https://github.com/${REPO}/releases)"
  else
    version="${REF#v}"
  fi
  asset="aftab-${version}-linux-${ARCH}.tar.gz"
  local base="https://github.com/${REPO}/releases/download/v${version}"
  info "Downloading AFTAB ${version} (${ARCH})"
  fetch "$base/SHA256SUMS" "$dest/SHA256SUMS" && fetch "$base/SHA256SUMS.minisig" "$dest/SHA256SUMS.minisig" \
    && fetch "$base/$asset" "$dest/$asset" || die "download failed from ${REPO}"
  verify_signature "$dest/SHA256SUMS" "$dest/SHA256SUMS.minisig"
  (cd "$dest" && grep -E "  ${asset//./\\.}\$" SHA256SUMS | sha256sum -c --quiet -) || die "the downloaded $asset does not match the release checksums"
  tar -xzf "$dest/$asset" -C "$dest" --strip-components=1
  rm -f "$dest/$asset" "$dest/SHA256SUMS" "$dest/SHA256SUMS.minisig"
}

# Two unprivileged users. aftab runs the TLS tunnel's wstunnel (a third-party program that listens on a public port and reads what strangers send:
# it must not be able to read the panel's database). aftab-panel runs the panel and its resolver with only the network capabilities (the root
# helper, aftab-helper.service, does what needs root).
make_user() {
  id "$1" >/dev/null 2>&1 && return 0
  useradd --system --user-group --no-create-home --home-dir /nonexistent --shell /usr/sbin/nologin "$1" >/dev/null 2>&1 || true
}

# Under systemd the panel runs as aftab-panel with the root helper beside it, never as root (D17): that needs setpriv (the installer reads the
# panel's files with the panel's rights through it), an iptables that is not the legacy one (its lock file only root may take; the panel runs
# iptables and ip6tables) and the two users. A server without one is refused before AFTAB is installed or changed, with the fix.
unprivileged_host() {
  command -v setpriv >/dev/null \
    || die "setpriv is missing. Fix: install util-linux (apt-get install util-linux, or dnf install util-linux), then run this installer again."
  local v alt=update-alternatives
  v=$({ iptables -V; ip6tables -V; } 2>/dev/null || true)  # no pipe into grep -q: pipefail would take its early exit for "not legacy"
  if [[ "$v" == *legacy* ]]; then
    command -v update-alternatives >/dev/null || alt=alternatives
    die "this server uses iptables-legacy, whose lock file only root may take, and the panel does not run as root. Fix: $alt --set iptables /usr/sbin/iptables-nft && $alt --set ip6tables /usr/sbin/ip6tables-nft, then run this installer again."
  fi
  make_user aftab
  make_user aftab-panel
  id aftab >/dev/null 2>&1 && id aftab-panel >/dev/null 2>&1 \
    || die "the users aftab and aftab-panel could not be made. Fix: useradd --system --user-group --no-create-home --home-dir /nonexistent --shell /usr/sbin/nologin aftab-panel (and the same for aftab), then run this installer again."
}

# Every certificate and key the settings name must be readable by aftab-panel, which serves them. Called only while the data directory is root's
# (take_data, or a first install). A path that resolves inside that directory is the panel's own file: the update makes the directory root's and
# then gives it back, so the panel can read it again. A path that resolves outside is the panel's to be given: the fix shows each one quoted
# (pasted, it can only ever name that file), names the setting, and offers clearing it, since a compromised panel could name another service's key
# to have it handed over. /etc/aftab-test is not inside /etc/aftab, and neither is a path written as /etc/aftab/../….
certs_readable() {
  local k f names="" files="" clear="" real data
  data=$(readlink -f "$DATA" 2>/dev/null || true)
  for k in web_cert_file web_key_file sub_cert_file sub_key_file; do
    f=$("$BIN" get "$k" 2>/dev/null || true)
    [[ -n "$f" && -e "$f" ]] || continue
    real=$(readlink -f -- "$f" 2>/dev/null || true)
    if [[ -n "$data" && -n "$real" && ( "$real" == "$data" || "$real" == "$data"/* ) ]]; then
      continue
    fi
    setpriv --reuid=aftab-panel --regid=aftab-panel --clear-groups test -r "$f" && continue
    f=$(printf '%q' "$f")
    names+="${names:+, }$k ($f)" files+="${files:+ }$f" clear+="${clear:+ && }sudo aftab set $k ''"
  done
  [[ -z "$files" ]] && return 0
  die "the aftab-panel user, which serves them, cannot read $names. Fix: if they are this panel's own certificate and key, chgrp aftab-panel $files && chmod g+r $files; if not, clear the settings: $clear; then run this installer again."
}

# An update of an unprivileged install: the panel owns the data directory, and root is about to work in it (the way back, the files it writes, the
# commands it runs). A panel that was compromised could have left a symlink there for root to follow, so the panel stops first, every symlink goes,
# and the directory is root's until give_data. (The VPN keeps running: it is kernel state.)
take_data() {
  [[ -d "$DATA" ]] || return 0
  [[ "$(stat -c %U "$DATA" 2>/dev/null)" == aftab-panel ]] || return 0
  info "Taking the data directory from the panel for the update"
  systemctl stop aftab aftab-dns >/dev/null 2>&1 || true
  pkill -KILL -u aftab-panel >/dev/null 2>&1 || true
  find "$DATA" /run/aftab -xdev -type l -delete 2>/dev/null || true
  find "$DATA" -xdev ! -type d -links +1 -delete 2>/dev/null || true  # a name for a file that has another (a hard link to a file of root's): only the panel's name goes
  find "$DATA" -xdev -type p -delete 2>/dev/null || true  # a FIFO in a file's place (.repo): root writing into it would wait for a reader for ever
  chown -R -h root:root "$DATA" && chmod 700 "$DATA" && TOOK=1
}

# The installer ended (an error, a full disk) between take_data and give_data: the panel gets its directory back and starts again, as before the update.
give_back() {
  (( TOOK )) || return 0
  TOOK=0
  chown -R -h aftab-panel:aftab-panel "$DATA" && systemctl start aftab aftab-dns >/dev/null 2>&1 || true
}

# The data directory goes to the panel's user (never through a link), and the files the tunnel service, which stays root, wrote in it before
# move out of it.
give_data() {
  if [[ -d "$DATA/tls" && ! -L "$DATA/tls" && ! -e "$DATA-tls" && "$(stat -c %u "$DATA/tls")" == 0 ]]; then mv "$DATA/tls" "$DATA-tls"; fi
  chown -R -h aftab-panel:aftab-panel "$DATA" && chmod 700 "$DATA" && TOOK=0
}

install_units() {
  local jgroup=""
  getent group systemd-journal >/dev/null 2>&1 && jgroup="SupplementaryGroups=systemd-journal"  # the support bundle reads the units' logs
  for svc in aftab aftab-dns aftab-tls; do
    local cmd=serve desc="AFTAB WireGuard panel" restart=3 after="network-online.target nftables.service" wants="network-online.target"
    # The panel says when it is ready and keeps saying it is alive while its database answers (aftab serve);
    # systemd restarts it after a minute of silence. Start waits for the network (30 s) and the first apply.
    local kind="Type=notify
NotifyAccess=main
WatchdogSec=60
TimeoutStartSec=120"
    [[ "$svc" != aftab ]] && kind="Type=simple"
    [[ "$svc" == aftab-dns ]] && cmd=dns desc="AFTAB DNS for domain routing rules" restart=1 after="$after aftab.service"
    [[ "$svc" == aftab-tls ]] && cmd=tunnel desc="AFTAB helpers: TLS tunnel for bridges, SOCKS5 exits" restart=2 after="$after aftab.service"
    # Hardening that changes nothing the service does: no gaining privileges through a setuid program, no /home or /root, no clock,
    # hostname or cgroup changes (systemd ignores a directive its version does not know).
    local caps="CapabilityBoundingSet=~CAP_SYS_BOOT CAP_SYS_TIME CAP_SYS_PTRACE CAP_SYS_RAWIO CAP_SYS_PACCT CAP_SYS_TTY_CONFIG CAP_LINUX_IMMUTABLE CAP_MKNOD CAP_AUDIT_CONTROL CAP_AUDIT_READ CAP_AUDIT_WRITE CAP_BLOCK_SUSPEND CAP_WAKE_ALARM CAP_SYSLOG CAP_MAC_ADMIN CAP_MAC_OVERRIDE"
    local who="# runs as root (the TLS service switches users for wstunnel and makes the SOCKS5 exits' devices; it runs only programs it copied and checked itself)"
    if [[ "$svc" != aftab-tls ]]; then
      # The panel and the resolver take requests from the internet and from every client: they run as an unprivileged user with the three network
      # capabilities and nothing else, in a sandbox. Root's work goes through the helper's socket.
      after="$after aftab-helper.service"
      wants="network-online.target aftab-helper.service"
      who="User=aftab-panel
Group=aftab-panel
$jgroup
Environment=AFTAB_HELPER=/run/aftab-helper/sock
RuntimeDirectory=aftab amneziawg
RuntimeDirectoryMode=0700
RuntimeDirectoryPreserve=yes
UMask=0077
AmbientCapabilities=CAP_NET_ADMIN CAP_NET_RAW CAP_NET_BIND_SERVICE
ProtectSystem=full
ReadWritePaths=$DATA
PrivateTmp=yes
ProtectKernelModules=yes
ProtectKernelLogs=yes
RestrictNamespaces=yes
RestrictAddressFamilies=AF_UNIX AF_INET AF_INET6 AF_NETLINK"
      caps="CapabilityBoundingSet=CAP_NET_ADMIN CAP_NET_RAW CAP_NET_BIND_SERVICE"
    fi
    cat > "/etc/systemd/system/$svc.service" <<EOF
[Unit]
Description=$desc
After=$after
Wants=$wants

[Service]
$kind
ExecStart=$BIN $cmd
Restart=always
RestartSec=$restart
LimitNOFILE=65535
# Stopping the panel leaves the VPN running; 'aftab down' stops traffic.
KillMode=mixed
$who
NoNewPrivileges=yes
ProtectHome=yes
ProtectClock=yes
ProtectHostname=yes
ProtectControlGroups=yes
LockPersonality=yes
RestrictRealtime=yes
RestrictSUIDSGID=yes
SystemCallArchitectures=native
$caps

[Install]
WantedBy=multi-user.target
EOF
  done
  # The helper: root, listening on a socket only the panel's user can reach, doing a few fixed things the panel cannot (aftab helper). It keeps
  # the hardening above but RestrictSUIDSGID (packages it installs set setgid bits: Tor's postinst chmods /var/lib/tor 02700); its own sandbox
  # stays light because it runs package managers and firewall tools.
  cat > /etc/systemd/system/aftab-helper.service <<EOF
[Unit]
Description=AFTAB root helper (what the unprivileged panel cannot do itself)
After=network-online.target
Before=aftab.service

[Service]
Type=simple
ExecStart=$BIN helper
Restart=always
RestartSec=2
RuntimeDirectory=aftab-helper
RuntimeDirectoryMode=0755
StateDirectory=aftab-helper
StateDirectoryMode=0755
NoNewPrivileges=yes
ProtectHome=yes
ProtectClock=yes
ProtectHostname=yes
ProtectControlGroups=yes
LockPersonality=yes
RestrictRealtime=yes
SystemCallArchitectures=native
CapabilityBoundingSet=~CAP_SYS_BOOT CAP_SYS_TIME CAP_SYS_PTRACE CAP_SYS_RAWIO CAP_SYS_PACCT CAP_SYS_TTY_CONFIG CAP_LINUX_IMMUTABLE CAP_MKNOD CAP_AUDIT_CONTROL CAP_AUDIT_READ CAP_AUDIT_WRITE CAP_BLOCK_SUSPEND CAP_WAKE_ALARM CAP_SYSLOG CAP_MAC_ADMIN CAP_MAC_OVERRIDE

[Install]
WantedBy=multi-user.target
EOF
  systemctl daemon-reload
  systemctl enable aftab-helper aftab aftab-dns aftab-tls >/dev/null 2>&1
}

svc_manager() {
  if [[ -d /run/systemd/system ]]; then echo systemd; else echo none; fi
}

start_services() {  # $1: the service manager; fails when the panel does not stay up
  case "$1" in
    systemd)
      systemctl restart aftab-helper || yellow "aftab-helper did not start (the panel cannot install updates, AmneziaWG or Tor, or keep kernel tuning, without it)"
      systemctl restart aftab
      systemctl restart aftab-dns || yellow "aftab-dns did not start (only needed for domain routing rules)"
      systemctl restart aftab-tls || yellow "aftab-tls did not start (only needed for bridges in TLS tunnel mode and SOCKS5 exits)"
      sleep 1
      systemctl is-active --quiet aftab ;;
    *) return 0 ;;
  esac
}

# The panel must answer its own health call (listening, database working, first apply made) within a minute: a
# service that is merely "active" can be crash-looping, and systemd restarts it forever.
panel_healthy() {  # $1: the service manager
  [[ "$1" == none ]] && return 0
  "$BIN" health --wait "${AFTAB_HEALTH_WAIT:-60}" >/dev/null 2>&1
}

# The way back: the program being replaced and the database as it is now, kept 7 days (the panel removes them), and
# what the update was. aftab rollback (or this installer, when the new version is not healthy) uses them.
keep_way_back() {
  local dir="$DATA/rollback" from
  from=$("$BIN" version 2>/dev/null | head -1 | tr -cd '0-9A-Za-z._+-' || true)  # goes into JSON: nothing else
  rm -rf "$dir" && mkdir -p "$dir" && chmod 700 "$dir"
  rm -f "$BIN.failed"
  # The record first: the panel's daily clean-up removes a way back only when its record is a week old.
  printf '{"from":"%s","to":"%s","at":%s}\n' "${from:-unknown}" "$(cat "$STAGE/VERSION")" "$(date +%s)" > "$dir/update.json"
  if "$BIN" backup "$dir/pre-update.db" >/dev/null 2>&1; then
    chmod 600 "$dir/pre-update.db"
    info "Database backed up"
  else
    yellow "the backup before updating failed; continuing (going back would keep the database as it is)"
    rm -f "$dir/pre-update.db"
  fi
  cp -p "$BIN" "$BIN.previous"
}

# The new version is not healthy: the old program is put back, and the database too when the update changed its
# layout (the old program cannot read the new one). aftab rollback does it; by hand only if the new program cannot
# even run that.
roll_back() {  # $1: why
  if ! "$BIN" rollback -y --no-start --reason "$1"; then
    mv -f "$BIN.previous" "$BIN"
    yellow "put the old program back by hand; if it refuses the database, restore the copy: aftab restore $DATA/rollback/pre-update.db"
  fi
}

detect_country() {
  local c
  c=$(curl -fsS --max-time 5 https://api.country.is 2>/dev/null | sed -n 's/.*"country":"\([A-Z][A-Z]\)".*/\1/p')
  [[ -z "$c" ]] && c=$(curl -fsS --max-time 5 https://ipinfo.io/country 2>/dev/null | tr -dc 'A-Z' | head -c 2)
  printf '%s' "$c"
}

iran_notice() {
  echo
  yellow "This server appears to be in Iran."
  echo "  Recommended for clients in Iran: install AFTAB on a server ABROAD, then in its panel open"
  echo "  Bridges → Add bridge and run the generated command on THIS server."
  echo
  if [[ -t 0 && -z "${AFTAB_YES:-}" ]]; then
    local ans=""
    read -rp "Install the full panel on this server anyway? [Y/n] " ans || true
    [[ "$ans" =~ ^[Nn] ]] && { echo "Nothing was installed."; exit 0; }
  fi
}

main() {
  local fresh=1 first_run="" country="" SVC
  docker_refuse
  [[ -f "$DATA/aftab.db" ]] && fresh=0
  # Before packages, so a refusal leaves the machine untouched.
  (( fresh )) && accept_eula
  if (( fresh )); then
    country=$(detect_country || true)
    [[ "$country" == IR ]] && iran_notice
  else
    info "Updating AFTAB (settings and clients are kept)"
  fi
  install_packages
  check_requirements
  SVC=$(svc_manager)
  [[ "$SVC" == systemd ]] && unprivileged_host
  STAGE="$(mktemp -d /usr/local/.aftab.XXXXXX)"
  trap 'rm -rf "$STAGE"; give_back' EXIT
  fetch_release "$STAGE"
  [[ -x "$STAGE/aftab" && -f "$STAGE/VERSION" ]] || die "the archive does not contain AFTAB"
  mkdir -p "$DATA" && chmod 700 "$DATA"
  take_data  # an unprivileged panel's data directory is root's for the rest of the installer's work in it

  # An update: the way back first (the old program and a copy of the database).
  local update=0
  if [[ -x "$BIN" && -f "$DATA/aftab.db" ]]; then
    update=1
    [[ "$SVC" == systemd ]] && certs_readable  # the server may have changed since: nothing is changed yet, and give_back restarts the panel
    keep_way_back
  fi
  install -m 755 "$STAGE/aftab" "$BIN.new" && mv -f "$BIN.new" "$BIN"
  printf '%s\n' "$REPO" > "$DATA/.repo"
  if [[ -n "$MIRROR" ]]; then printf '%s\n' "$MIRROR" > "$DATA/.mirror"; else rm -f "$DATA/.mirror"; fi
  date +%s > "$DATA/.eula-accepted"

  local restored=0
  local fetched=""
  if (( fresh )) && [[ -z "${AFTAB_RESTORE:-}" && -n "${AFTAB_RESTORE_URL:-}" ]]; then
    # cloud-init on a new server: the backup comes from where the old one pushed it (https, or this machine; the file may be
    # encrypted: AFTAB_RESTORE_PASSWORD). A backup is a database: it is never fetched over a plain http connection.
    [[ "$AFTAB_RESTORE_URL" == https://* || "$AFTAB_RESTORE_URL" == http://127.0.0.1[:/]* || "$AFTAB_RESTORE_URL" == http://localhost[:/]* ]] \
      || die "AFTAB_RESTORE_URL must be an https:// address"
    fetched="$DATA/.restore-url-$$"
    curl -fsSL --retry 3 --max-time 300 -o "$fetched" "$AFTAB_RESTORE_URL" || { rm -f "$fetched"; die "AFTAB_RESTORE_URL: the backup could not be downloaded"; }
    AFTAB_RESTORE="$fetched"
  fi
  if (( fresh )) && [[ -n "${AFTAB_RESTORE:-}" ]]; then
    # Moving from another server: its database (clients, keys, settings) instead of a new panel, so clients
    # keep their configs. Certificates are files of the old server: settings that name missing ones go.
    local src="$AFTAB_RESTORE" tmp="$DATA/.restore-$$.db"
    [[ -f "$src" ]] || die "AFTAB_RESTORE: there is no file $src"
    if head -c 9 "$src" | grep "AFTAB-ENC" >/dev/null; then
      [[ -n "${AFTAB_RESTORE_PASSWORD:-}" ]] || die "$src is an encrypted backup: set AFTAB_RESTORE_PASSWORD (the admin password it was made with)"
      printf '%s\n' "$AFTAB_RESTORE_PASSWORD" | "$BIN" decrypt-backup "$src" "$tmp" >/dev/null || die "the backup could not be opened (the password?)"
    else
      cp "$src" "$tmp"
    fi
    local lose=()
    [[ "${AFTAB_RESTORE_LOSE_SECRETS:-}" == 1 ]] && lose=(--lose-secrets)
    # stdout is the "Restored from" line. The dial address, bridges and missing programs are on stderr, which this keeps.
    "$BIN" restore ${lose[@]+"${lose[@]}"} "$tmp" >/dev/null || { rm -f "$tmp" "$fetched"; die "the backup could not be restored (above). A copy of aftab.db made by hand, whose secrets no key here opens: run this installer again with AFTAB_RESTORE_LOSE_SECRETS=1 to give them up"; }
    rm -f "$tmp" "$fetched"
    local k f
    for k in web_cert_file web_key_file sub_cert_file sub_key_file; do
      f=$("$BIN" get "$k")
      [[ -n "$f" && ! -f "$f" ]] && "$BIN" set "$k" "" >/dev/null && yellow "$k ($f) is not on this server: HTTPS is set up again below"
    done
    if [[ "$SVC" == systemd ]] && ! (certs_readable); then  # refused: the restored database goes, so the run after the fix restores afresh
      rm -f "$DATA/aftab.db" "$DATA/aftab.db-wal" "$DATA/aftab.db-shm"
      exit 1
    fi
    [[ -n "${AFTAB_PUBLIC_HOST:-}" ]] && "$BIN" set public_host "$AFTAB_PUBLIC_HOST" >/dev/null
    restored=1
    info "Restored the backup: clients, keys and settings of the old server"
  elif (( fresh )); then
    local args=()
    [[ -n "${AFTAB_USERNAME:-}" ]] && args+=(--username "$AFTAB_USERNAME")
    [[ -n "${AFTAB_PASSWORD:-}" ]] && args+=(--password "$AFTAB_PASSWORD")
    [[ -n "${AFTAB_PORT:-}" ]] && args+=(--port "$AFTAB_PORT")
    [[ -n "${AFTAB_PATH:-}" ]] && args+=(--path "$AFTAB_PATH")
    [[ -n "${AFTAB_WG_PORT:-}" ]] && args+=(--wg-port "$AFTAB_WG_PORT")
    # Small VPS skips AmneziaWG tools: default the inbound to plain WireGuard unless the owner set AFTAB_KIND.
    if [[ -n "${AFTAB_KIND:-}" ]]; then
      args+=(--kind "$AFTAB_KIND")
    elif [[ -n "${AFTAB_SMALL:-}" ]]; then
      args+=(--kind wg)
    fi
    [[ -n "${AFTAB_PUBLIC_HOST:-}" ]] && args+=(--public-host "$AFTAB_PUBLIC_HOST")
    [[ -z "${AFTAB_PUBLIC_HOST:-}" && -n "${AFTAB_DOMAIN:-}" ]] && args+=(--public-host "$AFTAB_DOMAIN")
    [[ -n "${AFTAB_NO_INBOUND:-}" ]] && args+=(--no-inbound)
    [[ -n "${AFTAB_BRAND:-}" ]] && args+=(--brand "$AFTAB_BRAND")
    # Default inbound is AmneziaWG: install its tools before init so the first apply is not dead.
    # Fall back to plain WireGuard only when AmneziaWG tools are still missing (Tor/component
    # failures must not abandon AWG if the tools themselves installed).
    if [[ "${AFTAB_SMALL:-}" != 1 ]]; then
      AFTAB_LOG_LEVEL=warn "$BIN" extras install || yellow "Some extras were not installed; try again later with: aftab extras install"
      if [[ -z "${AFTAB_KIND:-}" ]] && ! grep -q 'amneziawg:.*tools=true' < <("$BIN" extras status 2>/dev/null); then
        yellow "AmneziaWG tools are not present; default inbound will be plain WireGuard"
        args+=(--kind wg)
      fi
    fi
    first_run="$("$BIN" init ${args[@]+"${args[@]}"})" || die "initialisation failed"
    [[ -n "$country" ]] && "$BIN" set server_country "$country" >/dev/null 2>&1 || true
  fi

  local inst_web_port="" inst_sub_port="" inst_web_cert=""
  inst_web_port=$("$BIN" get web_port 2>/dev/null || true)
  inst_sub_port=$("$BIN" get sub_port 2>/dev/null || true)
  inst_web_cert=$("$BIN" get web_cert_file 2>/dev/null || true)

  [[ "$SVC" == systemd ]] || TOOK=0  # without systemd the panel runs as root (aftab serve, by hand): the data directory stays root's
  [[ "$SVC" == systemd ]] && install_units
  [[ "$SVC" == systemd ]] && give_data
  # The new binary's pins. A file that already matches is not downloaded. The previous file stays
  # until the new one is stored. This is before the panel starts, so the files are in place before
  # the update is reported. A failure is named; the panel still starts on the previous file.
  if (( update )) && [[ "${AFTAB_SMALL:-}" != 1 ]]; then
    AFTAB_LOG_LEVEL=warn "$BIN" component sync || true
  fi
  # A restored backup may need AmneziaWG before the panel's first apply. Fresh init already
  # installed the tools. An update refreshes them after the new program is up.
  if (( restored )) && [[ "${AFTAB_SMALL:-}" != 1 ]]; then
    AFTAB_LOG_LEVEL=warn "$BIN" extras install || yellow "Some extras were not installed; try again later with: aftab extras install"
  fi
  (( fresh )) && info "Panel"
  if ! start_services "$SVC" || ! panel_healthy "$SVC"; then
    # The new version did not become healthy: back to the previous one (an update), or stop here (a first install).
    if (( update )) && [[ -x "$BIN.previous" ]]; then
      red "AFTAB $(cat "$STAGE/VERSION") did not become healthy; going back to the previous version"
      roll_back "the new version did not become healthy within a minute"
      start_services "$SVC" || true
      die "the update was rolled back (the panel's log: journalctl -u aftab -n 50)"
    fi
    [[ "$SVC" == systemd ]] && journalctl -u aftab -n 30 --no-pager
    die "the panel failed to start"
  fi
  [[ "$SVC" == none ]] && yellow "No service manager — start the panel yourself: $BIN serve"
  [[ "$SVC" == systemd ]] && info "The panel runs as the unprivileged user aftab-panel; the root helper (aftab-helper.service) does the few things that need root"

  if command -v ufw >/dev/null && ufw status 2>/dev/null | grep "Status: active" >/dev/null; then
    [[ -n "$inst_web_port" ]] && ufw allow "$inst_web_port/tcp" >/dev/null || true
    [[ -n "$inst_sub_port" ]] && ufw allow "$inst_sub_port/tcp" >/dev/null || true
  fi
  if [[ "${AFTAB_SMALL:-}" == 1 ]]; then
    info "AFTAB_SMALL=1: skipped Tor, AmneziaWG and pinned components (install later with: aftab extras install)"
  elif (( restored )); then
    info "Applying the restored network"
    if ! "$BIN" apply >/dev/null 2>&1; then
      yellow "Network apply after install did not finish cleanly; check: aftab apply && aftab awg status"
    fi
  elif (( ! fresh )); then
    AFTAB_LOG_LEVEL=warn "$BIN" extras install || yellow "Some extras were not installed; try again later with: aftab extras install"
    "$BIN" apply >/dev/null 2>&1 || true
  else
    # Fresh init: extras already ran before init; apply once so the default AmneziaWG inbound is live.
    if ! "$BIN" apply >/dev/null 2>&1; then
      yellow "Network apply after install did not finish cleanly; check: aftab apply && aftab awg status"
    fi
  fi
  if (( fresh )) && [[ "$SVC" != none && -z "$inst_web_cert" ]]; then
    info "HTTPS"
    # AFTAB_SSL_ENDPOINT=yes: put the domain in client configs when a domain cert is issued (aftab ssl --endpoint).
    if [[ "${AFTAB_SSL_ENDPOINT:-}" == [Yy]* || "${AFTAB_SSL_ENDPOINT:-}" == 1 ]]; then
      "$BIN" ssl setup --endpoint || yellow "HTTPS was not set up; the panel runs over HTTP. Add it any time with: aftab ssl"
    else
      "$BIN" ssl setup || yellow "HTTPS was not set up; the panel runs over HTTP. Add it any time with: aftab ssl"
    fi
  fi

  echo
  if [[ -s "$DATA/components/sync.txt" ]]; then
    yellow "A component the new version requires was not stored:"
    cat "$DATA/components/sync.txt"
  fi
  green "AFTAB $("$BIN" version) is $([[ "$SVC" == none ]] && echo installed || echo running)."
  if (( fresh )); then
    echo
    "$BIN" info | sed '/^$/d'
    if (( restored )); then
      yellow "Sign in with the old server's admin username and password."
      host=$("$BIN" get public_host 2>/dev/null || true)
      if [[ -n "$host" ]]; then
        yellow "Clients dial ${host} (public_host). Point their domain here, or if this machine is not that address: aftab set public_host ADDRESS"
        yellow "When the address changes, they import their link again. Then confirm one handshake."
      else
        yellow "public_host is not set. Clients have nowhere to connect until: aftab set public_host ADDRESS"
      fi
    elif [[ -z "${AFTAB_RESULT:-}" ]]; then
      printf '%s\n' "$first_run" | grep 'Password' || true
      echo
      yellow "Save these credentials now — the password is not shown again (reset: aftab reset-admin)."
    fi
    if [[ -z "${AFTAB_NO_INBOUND:-}" ]] && (( ! restored )); then
      echo "A client named \"default\" is ready: open Clients in the panel, copy its link or scan its QR code, and connect."
    fi
    echo "Open the panel port (TCP) and the WireGuard ports (UDP) in your cloud firewall if it has one."
    if [[ -n "${AFTAB_RESULT:-}" ]]; then
      local pw="${AFTAB_PASSWORD:-$(printf '%s\n' "$first_run" | sed -n 's/^ *Password *: *//p' | head -1)}"
      ( umask 077; AFTAB_INFO_PASSWORD="$pw" "$BIN" info --json > "$AFTAB_RESULT" )
      chmod 600 "$AFTAB_RESULT"
      info "Result written to $AFTAB_RESULT"
    fi
  else
    "$BIN" info
  fi
  echo "Manage from the shell with: aftab help"
}

# bash -c has no source file. Only skip installation when another script sources this file.
if [[ "${BASH_SOURCE[0]:-$0}" == "$0" ]]; then
  host_preflight
  main
fi
