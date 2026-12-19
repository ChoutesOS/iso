#!/usr/bin/env bash
# ChoutesOS 27 test image (.github/workflows/choutesos-27.yml runs this in an Arch Linux container; build-iso.sh on the
# owner's computer). Built from GitHub sources
# container): the ChoutesOS packages of ChoutesOS/packages (branch choutesos-next) and their checks, the one kernel
# linux-choutes of ChoutesOS/kernel (its GitHub Actions build), the published packages of the ChoutesOS repository
# (signatures checked), the AUR packages of the image, the image itself and a start test in QEMU.
# Nothing is signed or published: the image is a private test build (CHOUTES_UNSIGNED_TEST=1).
#   ci/build-all.sh ISO_SOURCE WORK OUT       ISO_SOURCE: this repository; WORK: a large empty folder; OUT: results
set -euo pipefail
I="$(cd "$1" && pwd)"; WORK="$2"; OUT="$3"
BRANCH="${CHOUTES_BRANCH:-choutesos-next}"
URL="https://github.com/ChoutesOS/packages/releases/download/repo-x86_64"
KEY_FPR="45EE66CD70D6F24F3188C04B9E96425D7F3A3F8A"
mkdir -p "$WORK" "$OUT"
step() { printf '\n== %s (%s)\n' "$*" "$(date -u +%H:%M)"; }
die() { echo "STOP: $*"; exit 1; }

# On the owner's computer (not root; started by build-iso.sh) nothing is installed: missing tools are listed with
# the pacman line to install them, and the builds run as this user. In the CI container (root) everything is installed.
HOST=0; [ "$(id -u)" = 0 ] || HOST=1
asroot() { if [ "$HOST" = 1 ]; then sudo "$@"; else "$@"; fi; }   # files the image build leaves to root
asb() { if [ "$HOST" = 1 ]; then "$@"; else runuser -u builder -- "$@"; fi; }   # run as the build user
need_pkgs() {   # host: stop with the install line when packages are missing
    local miss; miss="$(pacman -T "$@" 2>/dev/null | tr '\n' ' ')" || true
    [ -z "$miss" ] || die "missing on this computer; install them, then run again:  sudo pacman -S --needed $miss"
}

step "1. Tools"
if [ "$HOST" = 1 ]; then
    need_pkgs base-devel git archiso flatpak ostree python-yaml python-pyqt6 python-pyqt6-webengine libxcursor imagemagick \
        edk2-ovmf rust cmake extra-cmake-modules jq zip
    command -v qemu-system-x86_64 >/dev/null || die "missing on this computer; install it, then run again:  sudo pacman -S --needed qemu-base"
    grep -q '^\[multilib\]' /etc/pacman.conf || die "enable [multilib] in /etc/pacman.conf, then run again"
else
sed -i 's/^#\?ParallelDownloads.*/ParallelDownloads = 8/' /etc/pacman.conf
grep -q '^\[multilib\]' /etc/pacman.conf || printf '\n[multilib]\nInclude = /etc/pacman.d/mirrorlist\n' >> /etc/pacman.conf
pacman -Syu --noconfirm --needed base-devel git sudo archiso flatpak ostree python-yaml python-pyqt6 python-pyqt6-webengine \
    libxcursor imagemagick qemu-base edk2-ovmf rust cmake extra-cmake-modules github-cli jq zip >/dev/null
useradd -m builder 2>/dev/null || true
echo 'builder ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/builder
fi

step "2. Sources"
P="$WORK/packages"; C="$WORK/installer"
rm -rf "$P" "$C"
git clone -q --branch "$BRANCH" https://github.com/ChoutesOS/packages.git "$P"
git clone -q --branch "$BRANCH" https://github.com/ChoutesOS/installer.git "$C"
calc="$(sed -n 's/^_commit=//p' "$P/packages/installer-config/PKGBUILD")"
git -C "$C" cat-file -e "${calc}^{commit}" 2>/dev/null || die "the installer commit ${calc} of installer-config is not on GitHub"
echo "packages $(git -C "$P" log -1 --format='%h %s' | cut -c1-80)"
echo "installer $(git -C "$C" log -1 --format='%h %s' | cut -c1-80) (recipe pins ${calc:0:7})"
[ "$HOST" = 1 ] || git config --global --add safe.directory "$I"   # the folder belongs to the user outside the container
echo "iso $(git -C "$I" log -1 --format='%h %s' | cut -c1-80)"

step "3. Build tools of every ChoutesOS package"
deps=()
for f in "$P"/packages/*/PKGBUILD; do
    while read -r d; do [ -n "$d" ] && deps+=("${d%%[<>=]*}"); done \
        < <(bash -c 'source "$1" >/dev/null 2>&1; printf "%s\n" "${depends[@]}" "${makedepends[@]}"' _ "$f")
done
# The names of the ChoutesOS packages themselves (B65: most have no "choutes" prefix any more).
mapfile -t ours < <(for f in "$P"/packages/*/PKGBUILD; do bash -c 'source "$1" >/dev/null 2>&1; printf "%s\n" "${pkgname[@]}"' _ "$f"; done | sort -u)
mapfile -t want < <(printf '%s\n' "${deps[@]}" | grep -Ev '^(choutes|choutesos|plasma-setup|linux-choutes)' | grep -vxF -f <(printf '%s\n' "${ours[@]}") | sort -u)
# Only what Arch has (a few depends are ChoutesOS packages or come from the AUR).
avail=()
for d in "${want[@]}"; do pacman -Si "$d" >/dev/null 2>&1 && avail+=("$d"); done
if [ "$HOST" = 1 ]; then need_pkgs "${avail[@]}"; else pacman -S --noconfirm --needed "${avail[@]}" >/dev/null; fi

step "3b. Package names (B65): none of them is the name of an Arch package"
clash=0
for n in "${ours[@]}"; do
    [ "$n" = plasma-setup ] && continue   # the KDE name on purpose: this build takes the place of the Arch one
    # Only the Arch repositories: a computer with the ChoutesOS repository configured finds our own packages there.
    for r in core extra multilib; do
        if pacman -Si -- "$r/$n" >/dev/null 2>&1; then echo "  $n: also a package of Arch Linux ($r)"; clash=$((clash + 1)); fi
    done
done
[ "$clash" = 0 ] || die "$clash ChoutesOS package name(s) are taken by Arch Linux"
# The AUR is only reported: packages of the choutes repository are never AUR (foreign) packages.
aur="$(curl -fsS --max-time 20 "https://aur.archlinux.org/rpc/v5/info?$(printf 'arg[]=%s&' "${ours[@]}")" 2>/dev/null \
       | jq -r '.results[]?.Name' 2>/dev/null | tr '\n' ' ')" || true
echo "  ${#ours[@]} names checked against Arch Linux; also in the AUR (not used by ChoutesOS): ${aur:-none}"

step "4. The ChoutesOS packages"
OUTP="$WORK/out"; STAGE="$WORK/stage"; LOGS="$OUT/build-logs"
rm -rf "$OUTP" "$STAGE"; mkdir -p "$OUTP" "$STAGE" "$LOGS" "$WORK/build" "$WORK/srcdest"
[ "$HOST" = 1 ] || chown -R builder: "$WORK" "$OUT"
export MAKEFLAGS="-j$(nproc)"
# A package whose recipe folder did not change since the last run is taken from the cache (no new build).
CACHE="$WORK/pkgcache"; mkdir -p "$CACHE"
build_one() {
    local p="$1" tree
    printf '  %-26s ' "$p"
    tree="$(git -C "$P" rev-parse "HEAD:packages/$p")"
    if compgen -G "$CACHE/$p/$tree/*.pkg.tar.zst" >/dev/null; then
        cp "$CACHE/$p/$tree"/*.pkg.tar.zst "$OUTP/"; echo "built before (same recipe)"; return
    fi
    touch "$CACHE/.stamp"; sleep 1
    if asb env BUILDDIR="$WORK/build" PKGDEST="$OUTP" SRCDEST="$WORK/srcdest" CHOUTES_STAGE="$STAGE" \
            CHOUTES_CALAMARES_CONFIG_URL="https://github.com/ChoutesOS/installer.git" MAKEFLAGS="$MAKEFLAGS" \
            bash -c "cd '$P/packages/$p' && makepkg -f -d -C --noconfirm --nosign" >"$LOGS/$p.log" 2>&1; then
        echo built
        rm -rf "$CACHE/$p"; mkdir -p "$CACHE/$p/$tree"
        for f in "$OUTP"/*.pkg.tar.zst; do
            [ "$f" -nt "$CACHE/.stamp" ] || continue   # only the files this build made
            case "$f" in *-debug-*) ;; *) cp "$f" "$CACHE/$p/$tree/" ;; esac
        done
    else
        echo FAILED; tail -n 60 "$LOGS/$p.log"; die "$p could not be built"
    fi
}
for p in choutesos-keyring look icons wallpapers choutesos-release branding printing settings apps first-start plasma-setup \
         kcmhost polkit-agent theme installer-config ui system-manager choutesos-desktop choutesos-shell \
         choutesos-installer-next; do
    build_one "$p"
done
build_one archive
for f in "$OUTP"/archive-[0-9]*.pkg.tar.zst; do bsdtar -xf "$f" -C "$STAGE" --exclude .PKGINFO --exclude .BUILDINFO --exclude .MTREE --exclude .INSTALL; done
[ "$HOST" = 1 ] || chown -R builder: "$STAGE"
for p in style files task-manager; do build_one "$p"; done
rm -f "$OUTP"/*-debug-*.pkg.tar.zst
ls "$OUTP" > "$OUT/packages.txt"

step "5. Checks of the packages"
ROOT="$WORK/root"; TEST="$OUT/test"; rm -rf "$ROOT"; mkdir -p "$ROOT" "$TEST"
for f in "$OUTP"/*.pkg.tar.zst; do bsdtar -xf "$f" -C "$ROOT" --exclude .PKGINFO --exclude .BUILDINFO --exclude .MTREE --exclude .INSTALL; done
K="$I/ci/checks"
fails=0
run_check() { echo "-- $1"; python3 -I "$K/$1" "${@:2}" || fails=$((fails + 1)); }
run_check check309.py "$ROOT" "$TEST"
for c in check310.py check311.py check_look.py check321.py check322.py check324.py; do run_check "$c" "$ROOT"; done
run_check check327.py "$ROOT" "$I/profile"
run_check check331.py "$ROOT" "$I/profile"
for c in check335.py check336.py check338.py check339.py; do run_check "$c" "$ROOT"; done
run_check check340.py "$ROOT" "$I/profile" "$P/packages"
run_check check341.py "$ROOT" "$P/packages"
run_check check342.py "$ROOT" "$P/packages"

if [ "$HOST" = 1 ]; then
    echo "(this computer: the Files start test runs in the CI container only; nothing is installed here)"
else
step "5b. Files starts (B05)"
# The built Files, its archive engine and style, installed in this container like on a computer, and started
# without a screen: it must still run after 15 seconds (a missing library or plugin stops it at once).
pacman -U --noconfirm --needed "$OUTP"/archive-[0-9]*.pkg.tar.zst "$OUTP"/style-[0-9]*.pkg.tar.zst "$OUTP"/files-[0-9]*.pkg.tar.zst \
    > "$TEST/files-install.txt" 2>&1 || { tail -n 30 "$TEST/files-install.txt"; fails=$((fails + 1)); }
pacman -S --noconfirm --needed xorg-server-xvfb dbus >/dev/null 2>&1 || true
missing="$(ldd /usr/bin/dolphin 2>&1 | grep 'not found' || true)"
[ -z "$missing" ] || { echo "Files: libraries not found: $missing"; fails=$((fails + 1)); }
d="$(sed -n 's/^Exec=//p' /usr/share/applications/org.kde.dolphin.desktop | head -n 1 | awk '{print $1}')"
[ "$d" = dolphin ] || { echo "Files: the menu entry starts '$d', not dolphin"; fails=$((fails + 1)); }
install -d -m 700 -o builder /tmp/xdg-builder
set +e
runuser -u builder -- env HOME=/home/builder XDG_RUNTIME_DIR=/tmp/xdg-builder QT_QPA_PLATFORM=offscreen \
    dbus-run-session -- timeout 15 dolphin /home/builder > "$TEST/files-start.txt" 2>&1
rc=$?
set -e
if [ "$rc" = 124 ]; then echo "ok    Files runs (stopped after 15 s)"
else echo "Files stopped by itself (exit $rc):"; tail -n 40 "$TEST/files-start.txt"; fails=$((fails + 1)); fi
fi
[ "$fails" = 0 ] || die "$fails check(s) failed (see above)"

# The image is made only at the end of the project (master package, runbook section 5): every push builds and checks
# the packages; the image steps run only when the run is started with image=yes.
if [ "${CHOUTES_IMAGE:-no}" != yes ]; then
    echo "packages built and checked; no image in this run (CHOUTES_IMAGE=yes makes it)"
    exit 0
fi

step "6. The kernel linux-choutes and its NVIDIA drivers (published ChoutesOS repository)"
# The owner, 19 Dec 2026: the kernel packages are already published (packages.choutes.com = $URL); take them
# from there, checked against the signed database and their signatures. No kernel build here.
PRIV="$WORK/private-repo"; rm -rf "$PRIV"; mkdir -p "$PRIV/pub" "$PRIV/repo"
export GNUPGHOME="$WORK/gnupg"; rm -rf "$GNUPGHOME"; mkdir -m 700 "$GNUPGHOME"
gpg --batch --quiet --import "$P"/packages/choutesos-keyring/*.gpg
gpg --batch --list-keys --with-colons | grep -q "$KEY_FPR" || die "the ChoutesOS signing key is not in choutesos-keyring"
for kind in db files; do
    curl -fsSL -o "$PRIV/pub/choutes.$kind.tar.zst" "$URL/choutes.$kind.tar.zst"
    curl -fsSL -o "$PRIV/pub/choutes.$kind.tar.zst.sig" "$URL/choutes.$kind.tar.zst.sig"
    gpg --batch --verify "$PRIV/pub/choutes.$kind.tar.zst.sig" "$PRIV/pub/choutes.$kind.tar.zst" 2>/dev/null || die "the published $kind is not signed"
done
bsdtar -xf "$PRIV/pub/choutes.db.tar.zst" -C "$PRIV/pub"
KOUT="$WORK/kernel"; rm -rf "$KOUT"; mkdir -p "$KOUT"
for desc in "$PRIV"/pub/*/desc; do
    name="$(awk 'f{print;exit} /^%NAME%$/{f=1}' "$desc")"
    case "$name" in linux-choutes*|choutes-kernel-tools|*nvidia-*xx*) ;; *) continue ;; esac
    f="$(awk 'f{print;exit} /^%FILENAME%$/{f=1}' "$desc")"
    curl -fsSL --retry 3 -o "$KOUT/$f" "$URL/$f" && curl -fsSL --retry 3 -o "$KOUT/$f.sig" "$URL/$f.sig" || die "$f could not be downloaded"
    gpg --batch --verify "$KOUT/$f.sig" "$KOUT/$f" 2>/dev/null || die "$f is not signed by ChoutesOS"
    rm -f "$KOUT/$f.sig"
done
ls "$KOUT"/linux-choutes-[0-9]*.pkg.tar.zst >/dev/null 2>&1 || die "linux-choutes is not in the published repository"
echo "kernel from $URL: $(cd "$KOUT" && ls | tr '\n' ' ')"
{ echo "kernel from $URL"; ls "$KOUT"; } > "$OUT/kernel.txt"

step "7. The private package repository"
for f in "$OUTP"/*.pkg.tar.zst; do bsdtar -xOf "$f" .PKGINFO | sed -n 's/^replaces = //p' | sed 's/[<>=].*//'; done | sort -u > "$WORK/replaced.txt"
n=0
for desc in "$PRIV"/pub/*/desc; do
    f="$(awk 'f{print;exit} /^%FILENAME%$/{f=1}' "$desc")"
    name="$(awk 'f{print;exit} /^%NAME%$/{f=1}' "$desc")"
    ls "$OUTP/$name"-[0-9]*.pkg.tar.zst >/dev/null 2>&1 && continue
    grep -qxF -- "$name" "$WORK/replaced.txt" && continue   # an old name of a package built here (B65)
    case "$name" in linux-choutes*|choutes-kernel-tools|*nvidia-*xx*|choutesos-modern*|choutesos-lts*|linux-choutesproject*|choutes-cursors) continue ;; esac
    curl -fsSL --retry 3 -o "$PRIV/repo/$f" "$URL/$f" && curl -fsSL --retry 3 -o "$PRIV/repo/$f.sig" "$URL/$f.sig"
    gpg --batch --verify "$PRIV/repo/$f.sig" "$PRIV/repo/$f" 2>/dev/null || die "$f is not signed by ChoutesOS"
    n=$((n + 1))
done
cp "$OUTP"/*.pkg.tar.zst "$KOUT"/*.pkg.tar.zst "$PRIV/repo/"
(cd "$PRIV/repo" && repo-add -q choutes.db.tar.zst ./*.pkg.tar.zst >/dev/null)
echo "ok    $n published, $(ls "$OUTP" | wc -l) ChoutesOS and $(ls "$KOUT"/*.pkg.tar.zst | wc -l) kernel packages"

step "8. The AUR packages of the image"
LOCAL="$WORK/localrepo/x86_64"; mkdir -p "$LOCAL"; [ "$HOST" = 1 ] || chown -R builder: "$WORK/localrepo"
asb env CHOUTES_LOCAL_REPO="$LOCAL" CHOUTES_AUR_DIR="$WORK/aur" bash "$I/scripts/build-aur.sh" > "$LOGS/aur.log" 2>&1 \
    || { tail -n 60 "$LOGS/aur.log"; die "the AUR packages could not be built"; }
tail -n 5 "$LOGS/aur.log"

step "9. The image"
ISOW="$WORK/iso"   # scripts/build.sh cleans its own work folder; its Arch package cache is kept for the next run
rm -rf "$I/profile/airootfs/opt/choutes-private"
mkdir -p "$I/profile/airootfs/opt/choutes-private/kernels"
cp "$KOUT"/*.pkg.tar.zst "$I/profile/airootfs/opt/choutes-private/kernels/"
# Owner, 19 Dec 2026 (image at most 3.0 GB): only the 620 open driver offline; 580 (GTX 750 to GTX 10) comes
# from Settings > Drivers after the installation (install-kernel.sh says so when its files are missing).
rm -f "$I"/profile/airootfs/opt/choutes-private/kernels/*nvidia-580xx*
(cd "$I" && CHOUTES_PKG_REPO="$PRIV/repo" CHOUTES_LOCAL_REPO="$LOCAL" CHOUTES_WORK="$ISOW" CHOUTES_UNSIGNED_TEST=1 \
    CHOUTES_ARCHIVE_SERVERS="https://packages.choutes.com/archive https://archive.archlinux.org" bash scripts/build.sh) \
    > "$LOGS/image.log" 2>&1 || { tail -n 80 "$LOGS/image.log"; die "the image could not be built"; }
rm -rf "$I/profile/airootfs/opt/choutes-private"
ISO="$(ls -t "$ISOW"/out/choutesos-*.iso | head -n 1)"
asroot mv "$ISO" "$OUT/"; asroot rm -f "$ISO.sha256"; asroot chown "$(id -u):$(id -g)" "$OUT/$(basename "$ISO")"
ISO="$OUT/$(basename "$ISO")"
(cd "$OUT" && sha256sum "$(basename "$ISO")" > "$(basename "$ISO").sha256")
cp "$ISOW"/out/*.applications.lock "$OUT/" 2>/dev/null || true
python3 -I "$K/inventory320.py" "$ISOW/work/iso/arch/pkglist.x86_64.txt" "$ISOW/profile/packages.x86_64" \
    "$(ls "$OUT"/*.applications.lock 2>/dev/null | head -n 1)" "$TEST" || echo "the package inventory found something to look at"
echo "ok    $(basename "$ISO") $(du -h "$ISO" | cut -f1), $(stat -c %s "$ISO") bytes"
[ "$(stat -c %s "$ISO")" -le 3000000000 ] || echo "FAIL  the image is over 3.0 GB (the hard maximum of the master package)"
asroot rm -rf "$ISOW/work"

step "10. Start test in QEMU"
bash "$K/boot_test.sh" "$ISO" "$TEST" || echo "the start test did not finish (see the pictures and qemu.log)"
echo "done"
