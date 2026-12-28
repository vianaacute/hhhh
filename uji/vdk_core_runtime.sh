#!/bin/sh
set -eu

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
TEST_DIR="$ROOT/sementara/vdk-core-runtime"

if [ -e "$TEST_DIR" ]; then
    echo "runtime integration test directory already exists    rm -f "$TEST_DIR/sementara/v5_masukan.vu" "$TEST_DIR/sementara/v5_keluaran.elf"
    rmdir "$TEST_DIR/sementara" "$TEST_DIR" 2>/dev/null || true $TEST_DIR" >&2
    exit 1
fi

mkdir -p "$TEST_DIR/sementara"

cleanup() {
    rm -f "$TEST_DIR/sementara/v5_masukan.vu" "$TEST_DIR/sementara/v5_keluaran.elf"
    rmdir "$TEST_DIR/sementara" "$TEST_DIR" 2>/dev/null || true
}
trap cleanup EXIT

{
    printf 'masukan <arus>\nmasukan <mem>\nmasukan <teks>\nmasukan <berkas>\nmasukan <bit>\n'
    for source in \
        "$ROOT/stdlib/apk/siklus_hidup.vu" \
        "$ROOT/stdlib/berry/kanvas_gambar.vu" \
        "$ROOT/arsitek-vu/ui-kit/inti/aplikasi/runtime_core.vu" \
        "$ROOT/stdlib/ui/hit_kotak.vu" \
        "$ROOT/arsitek-vu/ui-kit/inti/aplikasi/component.vu" \
        "$ROOT/arsitek-vu/ui-kit/inti/aplikasi/state.vu" \
        "$ROOT/arsitek-vu/ui-kit/inti/aplikasi/update.vu" \
        "$ROOT/arsitek-vu/ui-kit/inti/aplikasi/renderer.vu" \
        "$ROOT/arsitek-vu/ui-kit/inti/aplikasi/events.vu" \
        "$ROOT/arsitek-vu/ui-kit/inti/aplikasi/input.vu" \
        "$ROOT/arsitek-vu/ui-kit/inti/aplikasi/layout.vu" \
        "$ROOT/arsitek-vu/ui-kit/inti/aplikasi/native_render.vu" \
        "$ROOT/arsitek-vu/ui-kit/inti/aplikasi/mod.vu" \
        "$ROOT/uji/fixtures/vdk_core_runtime_body.vu"
    do
        sed '/^[[        rm -f "$TEST_DIR/sementara/v5_masukan.vu" "$TEST_DIR/sementara/v5_keluaran.elf"
        rmdir "$TEST_DIR/sementara" "$TEST_DIR" 2>/dev/null || truespace:]]*masukan[[:space:]]/d' "$source"
        printf '\n'
    done
} > "$TEST_DIR/sementara/v5_masukan.vu"

case "$(uname -m)" in
    x86_64|amd64) COMPILER="$ROOT/bin/vue-elf64-x86_64" ;;
    aarch64|arm64) COMPILER="$ROOT/bin/vue-elf64-arm64" ;;
    *) echo "unsupported architecture: $(uname -m)" >&2; exit 1 ;;
esac

(
    cd "$TEST_DIR"
    "$COMPILER"
    chmod +x sementara/v5_keluaran.elf
    ./sementara/v5_keluaran.elf
)
