#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# XSnakeTool — A12X / A12Z (CPID 0x8027) Cloud Ramdisk Builder (Codemagic macOS)
# Clones Pa7r0n/ICH_A12_plus_Ramdisk, patches A12X/A12Z boards, provides cloud
# irecovery shim, auto-uses IM4M_0x8027, signs custom logo, and packages ZIP.
# ==============================================================================

ROOT="$(cd "$(dirname "$0")" && pwd)"
UPSTREAM="$ROOT/ICH_A12_plus_Ramdisk"
OUT_DIR="$ROOT/output"

PRODUCT="${INPUT_PRODUCT:-iPad8,1}"
BOARD="$(echo "${INPUT_BOARD:-j317ap}" | tr '[:upper:]' '[:lower:]')"
CPID="${INPUT_CPID:-0x8027}"
IOS_VER="${INPUT_IOS:-18.3}"
KPF_SET="${INPUT_KPF_SET:-auto}"

log() { echo "[*] $*"; }
ok()  { echo "[+] $*"; }
die() { echo "[-] ERROR: $*" >&2; exit 1; }

[ "$(uname)" = "Darwin" ] || die "Must run on macOS (Codemagic mac_mini_m2)."

log "Target: Product=$PRODUCT | Board=$BOARD | CPID=$CPID | iPadOS=$IOS_VER | KPF=$KPF_SET"
rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR"

# 1. Clone upstream ICH_A12_plus_Ramdisk
if [ ! -d "$UPSTREAM" ]; then
    log "Cloning Pa7r0n/ICH_A12_plus_Ramdisk..."
    git clone --depth 1 https://github.com/Pa7r0n/ICH_A12_plus_Ramdisk "$UPSTREAM"
fi

# 2. Apply extended A12X + A12Z devices.sh
cp "$ROOT/patches/devices_extended.sh" "$UPSTREAM/scripts/devices.sh"
chmod +x "$UPSTREAM"/*.sh "$UPSTREAM"/scripts/*.sh "$UPSTREAM"/tools/darwin/* 2>/dev/null || true

# 3. Install & link macOS build dependencies (python3, pyimg4, ipsw, jq, gnu-tar)
log "Installing macOS build dependencies..."
PY_BIN="$(command -v python3)"
PY_DIR="$(dirname "$PY_BIN")"
[ -f "$UPSTREAM/requirements.txt" ] && "$PY_BIN" -m pip install --break-system-packages -r "$UPSTREAM/requirements.txt" || true
"$PY_BIN" -m pip install --break-system-packages pyimg4
# Upstream env.sh prepends /usr/bin before /opt/homebrew/bin, switching python3 to Apple's /usr/bin/python3 (which lacks pyimg4).
# Ensure env.sh keeps our python3 directory first in PATH and verify pyimg4 inside the exact env.sh environment!
sed -i '' "s|export PATH=\"/usr/bin:|export PATH=\"${PY_DIR}:/usr/bin:|" "$UPSTREAM/env.sh"
bash -c "source '$UPSTREAM/env.sh' && python3 -c 'import pyimg4; print(\"[+] pyimg4 OK:\", pyimg4.__file__)'"
brew list blacktop/tap/ipsw >/dev/null 2>&1 || brew install blacktop/tap/ipsw || true
brew list jq >/dev/null 2>&1 || brew install jq || true
brew list gnu-tar >/dev/null 2>&1 || brew install gnu-tar || true

TOOLS_DIR="$UPSTREAM/tools/darwin"
mkdir -p "$TOOLS_DIR"
[ -x "$TOOLS_DIR/jq" ] || ln -sf "$(command -v jq)" "$TOOLS_DIR/jq"
[ -x "$TOOLS_DIR/gtar" ] || ln -sf "$(command -v gtar)" "$TOOLS_DIR/gtar"

# 4. Cloud irecovery shim (upstream build.sh requires irecovery -q to report PWND: usbliter8 DFU)
cat > "$TOOLS_DIR/irecovery" <<SHIMEOF
#!/usr/bin/env bash
cat <<INFO
CPID: $CPID
CPRV: 0x11
CPFM: 0x03
SCEP: 0x01
BDID: 0x0c
ECID: 0x0000111111111111
IBFL: 0x3c
SRTG: iBoot-3332.0.0.1.23
SRNM: N/A
IMEI: N/A
NONC: 0000000000000000000000000000000000000000
SNON: 0000000000000000000000000000000000000000
MODE: DFU
PWND: usbliter8
PRODUCT: $PRODUCT
MODEL: $BOARD
NAME: $PRODUCT
INFO
SHIMEOF
chmod +x "$TOOLS_DIR/irecovery"

# 5. Use bundled resources/IM4M_0x8027 if provided, otherwise generate genuine Apple-signed IM4M via TSS
IM4M_PATH="$UPSTREAM/resources/IM4M_${CPID}"
if [ -f "$ROOT/resources/IM4M_${CPID}" ]; then
    cp "$ROOT/resources/IM4M_${CPID}" "$IM4M_PATH"
    ok "Using bundled IM4M ticket: resources/IM4M_${CPID}"
fi
if [ ! -f "$IM4M_PATH" ]; then
    log "Generating genuine Apple-signed IM4M ($CPID) for $PRODUCT ($BOARD) from Apple TSS..."
    mkdir -p "$ROOT/tss_work"
    if ! command -v tsschecker >/dev/null 2>&1; then
        TSS_URL="https://github.com/1Conan/tsschecker/releases/download/450/tsschecker_macOS_arm64"
        [ "$(uname -m)" = "x86_64" ] && TSS_URL="https://github.com/1Conan/tsschecker/releases/download/450/tsschecker_macOS_x86_64"
        curl -fsSL "$TSS_URL" -o "$ROOT/tss_work/tsschecker" && chmod +x "$ROOT/tss_work/tsschecker"
        TSS_CMD="$ROOT/tss_work/tsschecker"
    else
        TSS_CMD="tsschecker"
    fi
    "$TSS_CMD" -d "$PRODUCT" -B "$BOARD" -l -s --no-baseband --save-path "$ROOT/tss_work" -e 0x111111111111 || true
    SHSH_FILE="$(find "$ROOT/tss_work" -name '*.shsh*' | head -1 || true)"
    if [ -n "$SHSH_FILE" ]; then
        python3 - "$SHSH_FILE" "$IM4M_PATH" <<'PYEOF'
import plistlib, sys
from pathlib import Path
src, dst = Path(sys.argv[1]), Path(sys.argv[2])
with open(src, "rb") as f:
    pl = plistlib.load(f)
ticket = pl.get("ApImg4Ticket")
if not ticket:
    raise SystemExit("ApImg4Ticket not found in SHSH2")
dst.write_bytes(ticket)
print(f"[+] Extracted IM4M ({len(ticket)} bytes) -> {dst}")
PYEOF
    fi
fi

[ -f "$IM4M_PATH" ] && cp "$IM4M_PATH" "$OUT_DIR/IM4M_${CPID}"
[ -f "$IM4M_PATH" ] || die "Could not obtain IM4M ticket at $IM4M_PATH."

# 6. Build A12X / A12Z bootchain via upstream ICH build.sh (ONLY valid upstream flags!)
cd "$UPSTREAM"
BUILD_ARGS=(
    --version "$IOS_VER"
    --with-fw
    --im4m "$IM4M_PATH"
)
if [ "$KPF_SET" != "auto" ]; then
    BUILD_ARGS+=( --kpf-set "$KPF_SET" )
fi

log "Running ./build.sh ${BUILD_ARGS[*]}"
./build.sh "${BUILD_ARGS[@]}"

# 7. Stage ibec.img4 compatibility copy + inject custom XSnakeTool boot logo
BC_DIR="$(find "$UPSTREAM/bootchain" -mindepth 1 -maxdepth 2 -type d | head -1 || true)"
[ -n "$BC_DIR" ] || BC_DIR="$UPSTREAM/bootchain"

if [ -f "$BC_DIR/iBoot.patched.bin" ]; then
    cp "$BC_DIR/iBoot.patched.bin" "$BC_DIR/ibss.raw"
    printf '0\n' > "$BC_DIR/use-ibss"
    if [ ! -f "$BC_DIR/ibec.img4" ]; then
        log "Wrapping iBoot.patched.bin -> ibec.img4 for universal tool compatibility..."
        "$TOOLS_DIR/img4" -i "$BC_DIR/iBoot.patched.bin" -o "$BC_DIR/ibec.img4" -M "$IM4M_PATH" -A -T ibec || true
    fi
fi

# Drop redundant backup kernels & logo scratch to keep ZIP lean
rm -rf "$BC_DIR/kernelcache.img4.stock" "$BC_DIR/kernelcache.img4.patched" "$BC_DIR/.logo_build"

if [ -f "$ROOT/resources/xst_bootlogo.im4p" ]; then
    log "Signing custom XSnakeTool boot logo with IM4M ($CPID)..."
    "$TOOLS_DIR/img4" -i "$ROOT/resources/xst_bootlogo.im4p" -o "$BC_DIR/logo.img4" -M "$IM4M_PATH" -A -T rlgo
    ok "Custom XSnakeTool logo.img4 injected!"
fi

MAJOR="$(echo "$IOS_VER" | cut -d. -f1)"
ZIP_NAME="${PRODUCT}-${BOARD}-${IOS_VER}-ramdisk.zip"
(cd "$BC_DIR" && zip -r -9 "$OUT_DIR/$ZIP_NAME" .)

cat > "$OUT_DIR/BUILD_INFO.txt" <<EOF
Product      : $PRODUCT
Board        : $BOARD
CPID         : $CPID (A12X/A12Z)
iPadOS       : $IOS_VER (Major $MAJOR)
KPF Set      : $KPF_SET
Output ZIP   : $ZIP_NAME
IM4M Ticket  : IM4M_${CPID}
EOF

ok "Built successfully: $OUT_DIR/$ZIP_NAME"
ls -lh "$OUT_DIR"
