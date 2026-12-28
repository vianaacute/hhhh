#!/data/data/com.termux/files/usr/bin/sh
# Installer Termux untuk Vue-Lang / VDK.
set -eu

usage() {
    cat <<'EOF'
Pemakaian:
  sh INSTALL_TERMUX.sh [--dry-run] [--no-test] [--patch-arm64]

Opsi:
  --dry-run      Validasi dan tampilkan operasi tanpa menyalin berkas.
  --no-test      Lewati `br diagnosa` dan `br uji`.
  --patch-arm64  Jalankan PATCH_ARM64_TERMUX.sh setelah pemasangan.
EOF
}

DRY_RUN=0
RUN_TEST=1
PATCH_ARM64=0

for arg in "$@"; do
    case "$arg" in
        --dry-run) DRY_RUN=1 ;;
        --no-test) RUN_TEST=0 ;;
        --patch-arm64) PATCH_ARM64=1 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "[eror] opsi tidak dikenal: $arg" >&2; usage >&2; exit 2 ;;
    esac
done

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
ARCH="$(uname -m)"
TERMUX_PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"

case "$ARCH" in
    aarch64|arm64)
        COMPILER_NAME="vue-elf64-arm64"
        PERIFY_NAME="perify-arm64"
        BR_NAME="br-vu-arm64"
        ;;
    x86_64|amd64)
        COMPILER_NAME="vue-elf64-x86_64"
        PERIFY_NAME="perify-x86_64"
        BR_NAME="br-vu-x86_64"
        ;;
    i686|i386|x86)
        echo "[eror] arsitektur x86 32-bit belum didukung installer ini" >&2
        exit 1
        ;;
    *)
        echo "[eror] arsitektur tidak didukung: $ARCH" >&2
        exit 1
        ;;
esac

if [ "$DRY_RUN" = 0 ]; then
    if [ "${TERMUX_VERSION:-}" = "" ] && [ "${TERMUX_PREFIX#*/data/data/com.termux/}" = "$TERMUX_PREFIX" ]; then
        echo "[eror] jalankan di Termux atau gunakan --dry-run" >&2
        exit 1
    fi
fi

INSTALL_DIR="$TERMUX_PREFIX/share/vuelang"
BIN_DIR="$TERMUX_PREFIX/bin"

echo "[info] sumber       : $ROOT"
echo "[info] arsitektur   : $ARCH"
echo "[info] prefix       : $TERMUX_PREFIX"
echo "[info] pemasangan   : $INSTALL_DIR"

required_files="
bin/br
bin/$COMPILER_NAME
bin/$PERIFY_NAME
bin/$BR_NAME
berries-vu/sumber/utama.vu
arsitek-vu
stdlib
"

for required in $required_files; do
    if [ ! -e "$ROOT/$required" ]; then
        echo "[eror] berkas sumber diperlukan tidak ditemukan: $required" >&2
        exit 1
    fi
done

if [ ! -x "$ROOT/bin/$COMPILER_NAME" ]; then
    echo "[eror] compiler tidak executable: bin/$COMPILER_NAME" >&2
    exit 1
fi

if [ "$DRY_RUN" = 1 ]; then
    echo "[dry-run] mkdir -p $INSTALL_DIR $BIN_DIR"
    echo "[dry-run] salin bin, arsitek-vu, stdlib, berries-vu, uji, contoh"
    echo "[dry-run] symlink br, $COMPILER_NAME, $PERIFY_NAME, $BR_NAME"
    if [ "$PATCH_ARM64" = 1 ]; then
        echo "[dry-run] jalankan PATCH_ARM64_TERMUX.sh"
    fi
    exit 0
fi

mkdir -p "$INSTALL_DIR" "$BIN_DIR"

for dir in bin arsitek-vu stdlib berries-vu uji contoh; do
    if [ -e "$ROOT/$dir" ]; then
        rm -rf "$INSTALL_DIR/$dir"
        cp -a "$ROOT/$dir" "$INSTALL_DIR/$dir"
    fi
done

for file in PATCH_ARM64_TERMUX.sh VDK-2.0-FASE-0-AUDIT.md VDK-2.0-FASE-1-CORE-RUNTIME.md VDK-2.0-FASE-2-EVENT-INPUT.md; do
    if [ -f "$ROOT/$file" ]; then
        cp -a "$ROOT/$file" "$INSTALL_DIR/$file"
    fi
done

for command_name in br "$COMPILER_NAME" "$PERIFY_NAME" "$BR_NAME"; do
    target="$INSTALL_DIR/bin/$command_name"
    if [ -e "$target" ] || [ -L "$target" ]; then
        ln -sfn "$target" "$BIN_DIR/$command_name"
    else
        echo "[peringatan] target symlink tidak ditemukan: $target" >&2
    fi
done

if [ "$PATCH_ARM64" = 1 ]; then
    if [ "$ARCH" != "aarch64" ] && [ "$ARCH" != "arm64" ]; then
        echo "[eror] --patch-arm64 hanya tersedia untuk ARM64" >&2
        exit 1
    fi
    if [ -f "$INSTALL_DIR/PATCH_ARM64_TERMUX.sh" ]; then
        (cd "$INSTALL_DIR" && sh PATCH_ARM64_TERMUX.sh)
    fi
fi

if [ "$RUN_TEST" = 1 ]; then
    cd "$INSTALL_DIR"
    echo "[tes] br diagnosa"
    br diagnosa
    echo "[tes] br uji"
    br uji
fi

echo "[mantap] Vue-Lang / VDK terpasang di $INSTALL_DIR"
echo "[jalankan] br --help"
