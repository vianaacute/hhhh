#!/bin/sh
set -eu

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
TEST_DIR="$ROOT/sementara/vdk-native-phase4"

if [ -e "$TEST_DIR" ]; then
    echo "native phase 4 test directory already exists: $TEST_DIR" >&2
    exit 1
fi

mkdir -p "$TEST_DIR/sementara"

cleanup() {
    :
}
trap cleanup EXIT

case "$(uname -m)" in
    x86_64|amd64) COMPILER="$ROOT/bin/vue-elf64-x86_64" ;;
    aarch64|arm64) COMPILER="$ROOT/bin/vue-elf64-arm64" ;;
    *) echo "unsupported architecture: $(uname -m)" >&2; exit 1 ;;
esac

run_fixture() {
    fixture="$1"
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
            "$ROOT/uji/fixtures/$fixture.vu"
        do
            sed '/^[[:space:]]*masukan[[:space:]]/d' "$source"
            printf '\n'
        done
    } > "$TEST_DIR/sementara/v5_masukan.vu"

    (
        cd "$TEST_DIR"
        "$COMPILER"
        chmod +x sementara/v5_keluaran.elf
        ./sementara/v5_keluaran.elf
    )
}

run_fixture vdk_native_phase4_core_body
run_fixture vdk_native_phase4_render_body
run_fixture vdk_native_phase4_integration_body
