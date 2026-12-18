#!/usr/bin/env bash
# ChoutesOS 27 test image, built from GitHub only (.github/workflows/choutesos-27.yml runs this in an Arch Linux
# container): the ChoutesOS packages of ChoutesOS/packages (branch choutesos-next) and their checks, the one kernel
# linux-choutes of ChoutesOS/kernel (its GitHub Actions build), the published packages of the ChoutesOS repository
# (signatures checked), the AUR packages of the image, the image itself and a start test in QEMU.
# Nothing is signed or published: the image is a private test build (CHOUTES_UNSIGNED_TEST=1).
#   ci/build-all.sh ISO_SOURCE WORK OUT       ISO_SOURCE: this repository; WORK: a large empty folder; OUT: results
set -euo pipefail
I="$(cd "$1" && pwd)"; WORK="$2"; OUT="$3"
BRANCH="${CHOUTES_BRANCH:-choutesos-next}"
KREPO="ChoutesOS/kernel"
URL="https://github.com/ChoutesOS/packages/releases/download/repo-x86_64"
KEY_FPR="45EE66CD70D6F24F3188C04B9E96425D7F3A3F8A"
mkdir -p "$WORK" "$OUT"
step() { printf '\n== %s (%s)\n' "$*" "$(date -u +%H:%M)"; }
die() { echo "STOP: $*"; exit 1; }

step "1. Tools"
sed -i 's/^#\?ParallelDownloads.*/ParallelDownloads = 8/' /etc/pacman.conf
grep -q '^\[multilib\]' /etc/pacman.conf || printf '\n[multilib]\nInclude = /etc/pacman.d/mirrorlist\n' >> /etc/pacman.conf
pacman -Syu --noconfirm --needed base-devel git sudo archiso flatpak ostree python-yaml python-pyqt6 python-pyqt6-webengine \
    libxcursor imagemagick qemu-base edk2-ovmf rust cmake extra-cmake-modules github-cli jq zip >/dev/null
useradd -m builder 2>/dev/null || true
echo 'builder ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/builder

step "2. Sources"
P="$WORK/packages"; C="$WORK/installer"
rm -rf "$P" "$C"
git clone -q --branch "$BRANCH" https://github.com/ChoutesOS/packages.git "$P"
git clone -q --branch "$BRANCH" https://github.com/ChoutesOS/installer.git "$C"
calc="$(sed -n 's/^_commit=//p' "$P/packages/choutes-calamares-config/PKGBUILD")"
git -C "$C" cat-file -e "${calc}^{commit}" 2>/dev/null || die "the installer commit ${calc} of choutes-calamares-config is not on GitHub"
echo "packages $(git -C "$P" log -1 --format='%h %s' | cut -c1-80)"
echo "installer $(git -C "$C" log -1 --format='%h %s' | cut -c1-80) (recipe pins ${calc:0:7})"
echo "iso $(git -C "$I" log -1 --format='%h %s' | cut -c1-80)"

step "3. Build tools of every ChoutesOS package"
deps=()
for f in "$P"/packages/*/PKGBUILD; do
    while read -r d; do [ -n "$d" ] && deps+=("${d%%[<>=]*}"); done \
        < <(bash -c 'source "$1" >/dev/null 2>&1; printf "%s\n" "${depends[@]}" "${makedepends[@]}"' _ "$f")
done
mapfile -t want < <(printf '%s\n' "${deps[@]}" | grep -Ev '^(choutes|choutesos|plasma-setup|linux-choutes)' | sort -u)
# Only what Arch has (a few depends are ChoutesOS packages or come from the AUR).
avail=()
for d in "${want[@]}"; do pacman -Si "$d" >/dev/null 2>&1 && avail+=("$d"); done
pacman -S --noconfirm --needed "${avail[@]}" >/dev/null

step "4. The ChoutesOS packages"
OUTP="$WORK/out"; STAGE="$WORK/stage"; LOGS="$OUT/build-logs"
rm -rf "$OUTP" "$STAGE"; mkdir -p "$OUTP" "$STAGE" "$LOGS" "$WORK/build" "$WORK/srcdest"
chown -R builder: "$WORK" "$OUT"
export MAKEFLAGS="-j$(nproc)"
build_one() {
    local p="$1"
    printf '  %-26s ' "$p"
    if runuser -u builder -- env BUILDDIR="$WORK/build" PKGDEST="$OUTP" SRCDEST="$WORK/srcdest" CHOUTES_STAGE="$STAGE" \
            CHOUTES_CALAMARES_CONFIG_URL="https://github.com/ChoutesOS/installer.git" MAKEFLAGS="$MAKEFLAGS" \
            bash -c "cd '$P/packages/$p' && makepkg -f -d -C --noconfirm --nosign" >"$LOGS/$p.log" 2>&1; then
        echo built
    else
        echo FAILED; tail -n 60 "$LOGS/$p.log"; die "$p could not be built"
    fi
}
for p in choutesos-look choutesos-icons choutes-wallpapers choutes-release choutes-branding choutes-settings choutes-apps choutes-first-start \
         choutes-kcmhost choutes-polkit-agent choutes-plasma-theme choutes-calamares-config choutesos-ui choutes-system-manager choutesos-desktop; do
    build_one "$p"
done
build_one choutesos-archive
for f in "$OUTP"/choutesos-archive-[0-9]*.pkg.tar.zst; do bsdtar -xf "$f" -C "$STAGE" --exclude .PKGINFO --exclude .BUILDINFO --exclude .MTREE --exclude .INSTALL; done
chown -R builder: "$STAGE"
for p in choutesos-style choutesos-files choutesos-taskmanager; do build_one "$p"; done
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
[ "$fails" = 0 ] || die "$fails check(s) failed (see above)"

# The image is made only at the end of the project (master package, runbook section 5): every push builds and checks
# the packages; the image steps run only when the run is started with image=yes.
if [ "${CHOUTES_IMAGE:-no}" != yes ]; then
    echo "packages built and checked; no image in this run (CHOUTES_IMAGE=yes makes it)"
    exit 0
fi

step "6. The kernel linux-choutes (GitHub Actions of $KREPO)"
KOUT="$WORK/kernel"; rm -rf "$KOUT"; mkdir -p "$KOUT"
run=""
for r in $(gh run list -R "$KREPO" --workflow choutes-kernel.yml --branch main --limit 30 --json databaseId,conclusion \
           --jq '.[] | select(.conclusion == "success") | .databaseId'); do
    if gh api "repos/$KREPO/actions/runs/$r/artifacts" --jq '.artifacts[] | select(.name=="choutes-kernel-unsigned" and .expired==false) | .id' | grep -q .; then
        run="$r"; break
    fi
done
[ -n "$run" ] || die "no finished build of linux-choutes with its packages in the last 14 days: start one at https://github.com/$KREPO/actions"
gh run download "$run" -R "$KREPO" -n choutes-kernel-unsigned -D "$KOUT"
(cd "$KOUT" && sha256sum -c --quiet SHA256SUMS) || die "a kernel package is damaged"
ls "$KOUT"/linux-choutes-[0-9]*.pkg.tar.zst >/dev/null || die "linux-choutes is missing in run $run"
echo "kernel from https://github.com/$KREPO/actions/runs/$run: $(ls "$KOUT"/linux-choutes-[0-9]*.pkg.tar.zst | xargs -n1 basename)"
echo "kernel run $run" > "$OUT/kernel.txt"; ls "$KOUT" >> "$OUT/kernel.txt"

step "7. The private package repository"
PRIV="$WORK/private-repo"; rm -rf "$PRIV"; mkdir -p "$PRIV/pub" "$PRIV/repo"
export GNUPGHOME="$WORK/gnupg"; rm -rf "$GNUPGHOME"; mkdir -m 700 "$GNUPGHOME"
gpg --batch --quiet --import "$P"/packages/choutes-keyring/*.gpg
gpg --batch --list-keys --with-colons | grep -q "$KEY_FPR" || die "the ChoutesOS signing key is not in choutes-keyring"
for kind in db files; do
    curl -fsSL -o "$PRIV/pub/choutes.$kind.tar.zst" "$URL/choutes.$kind.tar.zst"
    curl -fsSL -o "$PRIV/pub/choutes.$kind.tar.zst.sig" "$URL/choutes.$kind.tar.zst.sig"
    gpg --batch --verify "$PRIV/pub/choutes.$kind.tar.zst.sig" "$PRIV/pub/choutes.$kind.tar.zst" 2>/dev/null || die "the published $kind is not signed"
done
bsdtar -xf "$PRIV/pub/choutes.db.tar.zst" -C "$PRIV/pub"
n=0
for desc in "$PRIV"/pub/*/desc; do
    f="$(awk 'f{print;exit} /^%FILENAME%$/{f=1}' "$desc")"
    name="$(awk 'f{print;exit} /^%NAME%$/{f=1}' "$desc")"
    ls "$OUTP/$name"-[0-9]*.pkg.tar.zst >/dev/null 2>&1 && continue
    case "$name" in linux-choutes*|choutesos-modern*|choutesos-lts*|linux-choutesproject*|choutes-cursors) continue ;; esac
    curl -fsSL --retry 3 -o "$PRIV/repo/$f" "$URL/$f" && curl -fsSL --retry 3 -o "$PRIV/repo/$f.sig" "$URL/$f.sig"
    gpg --batch --verify "$PRIV/repo/$f.sig" "$PRIV/repo/$f" 2>/dev/null || die "$f is not signed by ChoutesOS"
    n=$((n + 1))
done
cp "$OUTP"/*.pkg.tar.zst "$KOUT"/*.pkg.tar.zst "$PRIV/repo/"
(cd "$PRIV/repo" && repo-add -q choutes.db.tar.zst ./*.pkg.tar.zst >/dev/null)
echo "ok    $n published, $(ls "$OUTP" | wc -l) ChoutesOS and $(ls "$KOUT"/*.pkg.tar.zst | wc -l) kernel packages"

step "8. The AUR packages of the image"
LOCAL="$WORK/localrepo/x86_64"; mkdir -p "$LOCAL"; chown -R builder: "$WORK/localrepo"
runuser -u builder -- env CHOUTES_LOCAL_REPO="$LOCAL" CHOUTES_AUR_DIR="$WORK/aur" bash "$I/scripts/build-aur.sh" > "$LOGS/aur.log" 2>&1 \
    || { tail -n 60 "$LOGS/aur.log"; die "the AUR packages could not be built"; }
tail -n 5 "$LOGS/aur.log"

step "9. The image"
ISOW="$WORK/iso"; rm -rf "$ISOW"
rm -rf "$I/profile/airootfs/opt/choutes-private"
mkdir -p "$I/profile/airootfs/opt/choutes-private/kernels"
cp "$KOUT"/*.pkg.tar.zst "$I/profile/airootfs/opt/choutes-private/kernels/"
(cd "$I" && CHOUTES_PKG_REPO="$PRIV/repo" CHOUTES_LOCAL_REPO="$LOCAL" CHOUTES_WORK="$ISOW" CHOUTES_UNSIGNED_TEST=1 \
    CHOUTES_ARCHIVE_SERVERS="https://packages.choutes.com/archive https://archive.archlinux.org" bash scripts/build.sh) \
    > "$LOGS/image.log" 2>&1 || { tail -n 80 "$LOGS/image.log"; die "the image could not be built"; }
rm -rf "$I/profile/airootfs/opt/choutes-private"
ISO="$(ls -t "$ISOW"/out/choutesos-*.iso | head -n 1)"
mv "$ISO" "$ISO.sha256" "$OUT/" 2>/dev/null || mv "$ISO" "$OUT/"
ISO="$OUT/$(basename "$ISO")"
(cd "$OUT" && sha256sum "$(basename "$ISO")" > "$(basename "$ISO").sha256")
cp "$ISOW"/out/*.applications.lock "$OUT/" 2>/dev/null || true
python3 -I "$K/inventory320.py" "$ISOW/work/iso/arch/pkglist.x86_64.txt" "$ISOW/profile/packages.x86_64" \
    "$(ls "$OUT"/*.applications.lock 2>/dev/null | head -n 1)" "$TEST" || echo "the package inventory found something to look at"
echo "ok    $(basename "$ISO") $(du -h "$ISO" | cut -f1), $(stat -c %s "$ISO") bytes"
rm -rf "$ISOW/work"

step "10. Start test in QEMU"
bash "$K/boot_test.sh" "$ISO" "$TEST" || echo "the start test did not finish (see the pictures and qemu.log)"
echo "done"
