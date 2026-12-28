# VDK 2.0 — Fase 2: Event Dispatcher & Input System

## Ringkasan

Status fase: **PARTIAL — belum memenuhi seluruh kriteria penyelesaian**.

Jalur input sintetis host → hit test → dispatcher → handler runtime → state →
dirty scheduler → pixel buffer Berry telah berjalan dan dibuktikan oleh tes.
Namun, backend saat ini tidak menyediakan pemanggilan fungsi Vue-Lang
arbitrer/indirect call yang diperlukan untuk API callback aplikasi umum.
Implementasi menyediakan callback bernama dengan dispatcher registry yang
benar-benar dijalankan untuk aksi state dan control VDK. Fungsi Vue-Lang
arbitrer belum dapat direferensikan sebagai pointer callback oleh compiler.
Input perangkat Android juga belum terhubung; pengujian input di fase ini
seluruhnya sintetis.

## Arsitektur Event Dispatcher

- Registry listener berbatas kapasitas, dialokasikan bersama konteks aplikasi
  dan menggunakan kapasitas dependensi runtime. ID listener dan ID event
  monotonik memberi identitas yang dapat diperiksa.
- Tiap event menyimpan jenis, target, current target, koordinat, nilai,
  status cancellation, stop-propagation, dan prevent-default.
- Dispatch memfilter listener berdasarkan komponen dan jenis event, lalu
  membubble dari target ke parent. Listener pada satu komponen berjalan dalam
  urutan registrasi. Tidak ada prioritas listener eksplisit.
- `vdk_event_off` menghapus listener; penghapusan komponen membersihkan listener
  dan capture pointer terkait. Shutdown aplikasi membersihkan registry dan
  slot capture.
- Cancellation menghentikan listener berikutnya dan bubbling. Stop-propagation
  menyelesaikan listener pada komponen saat ini lalu menghentikan bubbling.
  Prevent-default mencatat flag yang dapat diperiksa; runtime belum memiliki
  tindakan default generik yang bisa dicegah.
- Jika aksi handler gagal, error `9` dicatat dan sisa dispatch (termasuk
  bubbling) dihentikan agar error tidak merusak pemrosesan berikutnya.

### API event dan handler

- Registrasi aksi state: `vdk_event_on_state_set` dan
  `vdk_event_on_state_add`.
- Registrasi kontrol event: `vdk_event_on_cancel`,
  `vdk_event_on_stop_propagation`, dan `vdk_event_on_prevent_default`.
- Registrasi callback bernama: `vdk_event_on_callback`,
  `vdk_event_on_callback_state_set`, dan `vdk_event_on_callback_state_add`.
  Callback ID 1–5 memetakan ke handler state-set, state-add, cancel,
  stop-propagation, dan prevent-default.
- Penghapusan dan dispatch: `vdk_event_off` dan `vdk_event_dispatch`.
- Konteks/hasil event dapat dibaca melalui `vdk_event_id_terakhir`,
  `vdk_event_jenis`, `vdk_event_target`, `vdk_event_current_target`,
  `vdk_event_x`, `vdk_event_y`, `vdk_event_nilai`, `vdk_event_dibatalkan`,
  `vdk_event_default_dicegah`, dan `vdk_event_jumlah_listener`.

Handler saat ini menjalankan operasi runtime state atau kontrol dispatcher,
tidak menyimpan callback sebagai data pasif. Callback bernama dapat diregister
dan dipanggil melalui action type 6; handler terdaftar dieksekusi sesuai
callback ID. Fungsi Vue-Lang arbitrer dan callback dengan pointer-fungsi
dinamis belum dapat dipanggil melalui backend yang tersedia; dukungan itu
berstatus **BLOCKED** sampai kemampuan compiler tersedia atau ditambahkan
sebagai perluasan backend terpisah.

## Arsitektur Input System

Input dipisah sebagai adapter host sintetis dari dispatcher. API utama:

- `vdk_input_pointer` untuk pointer umum; `vdk_input_mouse` dan
  `vdk_input_touch` adalah wrapper.
- Pointer/touch memiliki down, move, up, dan cancel; capture pointer dibatasi
  16 slot dan touch multi-pointer diuji.
- `vdk_input_keyboard` memiliki key-down, key-up, dan key-repeat.
- `vdk_input_teks` menerima satu Unicode scalar/codepoint, bukan string atau
  rangkaian composition/IME.
- `vdk_component_fokus` mengelola fokus dan mengirim focus-gained/lost.
- `vdk_input_gesture` mengirim event gesture sintetis; pengenalan gesture dari
  rangkaian gerak belum diimplementasikan.

Jenis event yang digunakan: pointer 1–4, touch 5–8, keyboard 9–11, teks 12,
focus gained/lost 13–14, dan gesture 15. Semua event input hanya diproses saat
aplikasi aktif. API ini belum membaca perangkat OS. Status Android native:
**BLOCKED / belum terhubung**; tidak ada klaim bahwa input Android berjalan.

## Hit testing

`vdk_component_hit_test` menggunakan helper layout/hit-test yang sudah ada,
`hk_dalam_titik`, tanpa membuat algoritme geometri kedua. Komponen dengan ID
lebih tinggi diperiksa lebih dahulu, konsisten dengan urutan gambar renderer
yang membuat komponen lebih baru berada di atas. Hit test melewati komponen
yang tidak menerima input, tidak aktif, atau tersembunyi; visibilitas leluhur
juga diperiksa.

Koordinat dan bounds memakai ruang koordinat absolut pixel seperti renderer
Fase 1. Sistem layout saat ini tidak menyediakan transformasi koordinat, jadi
tidak ada transformasi tambahan atau dukungan koordinat lokal.

## Integrasi runtime, state, dan renderer

- Registry/capture dimiliki memori aplikasi dan dibersihkan saat shutdown.
- Penghapusan komponen membersihkan listener, binding state, dan capture pointer
  untuk komponen pada subtree yang dihapus.
- Dispatch/input saat aplikasi tidak aktif ditolak.
- Handler state menggunakan `vdk_state_set`; binding state yang telah ada
  menandai komponen terkait dirty. Renderer software Berry menggambar ulang
  state tersebut ke pixel buffer.
- Tes integrasi menjalankan pointer-down sintetis pada target bertumpuk,
  memverifikasi target dan konteks event, perubahan state dan dirty component,
  lalu memeriksa nilai pixel buffer setelah render.

## File dibuat dan diubah

Dibuat:

- `arsitek-vu/ui-kit/inti/aplikasi/events.vu`
- `arsitek-vu/ui-kit/inti/aplikasi/input.vu`

Diubah:

- `arsitek-vu/ui-kit/inti/aplikasi/runtime_core.vu`
- `arsitek-vu/ui-kit/inti/aplikasi/component.vu`
- `arsitek-vu/ui-kit/inti/aplikasi/renderer.vu`
- `arsitek-vu/ui-kit/inti/aplikasi/mod.vu`
- `uji/vdk_core_runtime.sh`
- `uji/fixtures/vdk_core_runtime_body.vu`

## Status implementasi

| Area | Status | Catatan |
|---|---|---|
| Event identity, filtering, registration/unregistration, dispatch | **IMPLEMENTED** | Registry berbatas kapasitas dan urutan registrasi deterministik. |
| Bubbling, cancellation, stop propagation | **IMPLEMENTED** | Capture phase tidak tersedia. |
| Callback aksi bawaan/bernama dan error handling | **IMPLEMENTED** | Registry callback ID dieksekusi; error menghentikan dispatch event tersebut. |
| Callback Vue-Lang arbitrer | **BLOCKED** | Backend tidak menyediakan indirect-call yang terverifikasi. |
| Pointer/mouse/touch sintetis | **IMPLEMENTED** | Touch multi-pointer dan capture berbatas 16 slot. |
| Keyboard, focus, dan codepoint teks sintetis | **IMPLEMENTED** | Belum ada IME/composition atau koneksi perangkat OS. |
| Gesture | **PARTIAL** | Event dapat diinjeksi; gesture recognition belum ada. |
| Hit test, visibility, input opt-out | **IMPLEMENTED** | Koordinat absolut; transformasi layout tidak didukung. |
| Lifecycle dan cleanup komponen | **IMPLEMENTED** | Listener/capture dibersihkan saat subtree dihapus dan shutdown. |
| State → scheduler → Berry pixel buffer | **IMPLEMENTED** | Dibuktikan end-to-end pada tes fokus host. |
| Integrasi Android native | **BLOCKED** | Tidak ada sumber event native yang terhubung. |
| ARM64 | **COMPILE BLOCKED** | Probe compiler ARM64 tidak dapat dijalankan pada host x86_64 (`Exec format error`); tidak ada hasil eksekusi ARM64. |

## Hasil pengujian

- Baseline sebelum Fase 2 (catatan Fase 1): `./bin/br uji` — **48 lulus,
  0 gagal**.
- Fokus runtime/event setelah implementasi: `sh uji/vdk_core_runtime.sh` —
  **22 kelompok lulus**, termasuk EVENT-01 sampai EVENT-08.
- Regresi workspace setelah implementasi: `./bin/br uji` — **48 lulus,
  0 gagal** (`ringkas:48:0`).
- `git diff --check` — lulus.
- Smoke command `./bin/br bangun` dicoba, tetapi checkout ini tidak memiliki
  `sumber/utama.vu`; perintah berhenti sebelum kompilasi. Karena itu, hasil
  smoke Fase 1 yang tercatat sebelumnya tidak dianggap sebagai validasi build
  ulang pada perubahan ini.
- ARM64: probe compile tidak dapat dijalankan pada host x86_64 karena binary
  compiler ARM64 memiliki format executable ARM64 (`Exec format error`);
  eksekusi ARM64 tidak diklaim.
- Perangkat Android tidak diuji.

## Pemasangan Termux

Pemasangan native Termux disiapkan melalui `INSTALL_TERMUX.sh`. Script
memasang toolchain ke `$PREFIX/share/vuelang`, membuat symlink executable ke
`$PREFIX/bin`, menjalankan diagnosa/regresi bila diminta, dan mendukung
rebuild ARM64 melalui opsi `--patch-arm64`.

Petunjuk lengkap tersedia di [TERMUX_INSTALL.md](</workspaces/hhhh/TERMUX_INSTALL.md>).
Pemasangan ini membuktikan toolchain dapat disiapkan untuk Termux; ini tidak
membuktikan koneksi AInput/NativeActivity atau APK Android nyata.

## Keterbatasan, risiko, dan rekomendasi

1. Fase ini tidak boleh dinyatakan selesai sebelum aplikasi dapat mendaftarkan
   callback Vue-Lang arbitrer dan callback tersebut diuji melalui event nyata.
2. Sumber input platform harus ditambahkan sebagai adapter terpisah dan
   diverifikasi pada Android sebelum menyatakan dukungan native.
3. Default action, capture phase, IME/composition, gesture recognition, serta
   kebijakan fokus/capture saat suspend masih belum tersedia.
4. Jalankan suite dan smoke build pada ARM64 ketika host/compiler target
   tersedia.
5. Setelah dukungan callback/runtime dan adapter native diputuskan, lanjutkan
   validasi fase berikutnya sesuai urutan proyek; fase berikutnya tidak dimulai
   sebagai bagian dari pekerjaan ini.
