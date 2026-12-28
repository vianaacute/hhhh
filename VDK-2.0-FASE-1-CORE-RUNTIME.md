# VDK 2.0 — Fase 1: Core Runtime

## Ringkasan

Fase ini menambahkan runtime inti Vue-Lang di UI Kit tanpa mengganti compiler,
bahasa, toolchain, atau API facade yang telah ada. Aplikasi dapat membuat
konteks runtime berbatas kapasitas, menjalankan transisi lifecycle, menyimpan
tree komponen, mengikat state numerik secara eksplisit, menjadwalkan komponen
kotor, dan menggambar hasilnya ke pixel buffer software Berry.

Validasi host x86_64 membuktikan modul dapat dibangun dan dieksekusi melalui
CLI proyek, perubahan state terikat mengubah pixel buffer, 14 kelompok tes
fokus lulus, dan seluruh 48 tes workspace lulus. Ini belum membuktikan bahwa
compiler menjalankan program UI Vue-Lang sebagai aplikasi, bahwa hasil tampil
di Android Surface, atau bahwa runtime memiliki event/input, state otomatis,
renderer GPU, dan layanan native Android.

## Arsitektur yang dibangun

```text
aplikasi Vue-Lang / pemanggil API
  └─ ui-kit/inti/aplikasi/mod.vu (facade; API lama tetap)
      ├─ runtime_core.vu ── stdlib/apk/siklus_hidup.vu
      │                  └─ stdlib/berry/kanvas_gambar.vu
      ├─ component.vu
      ├─ state.vu ───────── component.vu + update.vu
      ├─ update.vu
      └─ renderer.vu ────── component.vu + state.vu
                           └─ stdlib/berry/kanvas_gambar.vu
```

Konteks aplikasi dan tabel-tabel runtime disimpan dalam satu alokasi memori
berukuran tetap, dengan kapasitas yang ditentukan saat pembuatan. Aplikasi
membuat canvas software Berry pada inisialisasi; resource eksternal yang
didukung didaftarkan eksplisit dan dilepas saat diminta atau saat shutdown.
Runtime tidak memakai garbage collector.

## File dan API

### Modul runtime

- `arsitek-vu/ui-kit/inti/aplikasi/mod.vu` — facade mengimpor modul runtime
  serta mempertahankan `ui_versi_sdk()` dan `ui_mode_render_nama(kode)`.
- `arsitek-vu/ui-kit/inti/aplikasi/runtime_core.vu` — konteks, kapasitas,
  lifecycle aplikasi, error terakhir, canvas, registrasi/kepemilikan resource,
  dan cleanup.
- `arsitek-vu/ui-kit/inti/aplikasi/component.vu` — registry ID berurutan,
  hubungan parent/child/sibling, status, bounds, penghapusan subtree.
- `arsitek-vu/ui-kit/inti/aplikasi/state.vu` — state numerik, versi, binding
  state-komponen eksplisit, invalidation, dan pelepasan binding.
- `arsitek-vu/ui-kit/inti/aplikasi/update.vu` — dirty flag, penghitungan
  komponen kotor, pengambilan update, dan penyelesaian update.
- `arsitek-vu/ui-kit/inti/aplikasi/renderer.vu` — render CPU ke canvas Berry,
  penghitung frame, jumlah render komponen, dan akses pixel buffer.

### Kontrak fungsi yang tersedia

- Aplikasi: `vdk_app_buat`, `vdk_app_status`, `vdk_app_mulai`,
  `vdk_app_jeda`, `vdk_app_lanjutkan`, `vdk_app_hentikan`, `vdk_app_tutup`,
  `vdk_app_galat_terakhir`, `vdk_app_bersihkan_galat`, `vdk_app_canvas`.
- Resource: `vdk_app_resource_miliki(app, ptr, ukuran)` mendaftarkan blok
  memori yang dialokasikan pemanggil; overlap dengan pool/canvas/runtime dan
  resource aktif lain ditolak. `vdk_app_resource_lepas` melepas blok milik
  aplikasi; `vdk_app_tutup` membersihkan resource terdaftar dan canvas.
- Komponen: `vdk_component_buat`, `vdk_component_parent`,
  `vdk_component_anak_pertama`, `vdk_component_saudara_berikut`,
  `vdk_component_batas`, `vdk_component_hapus`, `vdk_component_status`,
  `vdk_component_kotor`, `vdk_component_selesaikan`.
- State: `vdk_state_buat`, `vdk_state_baca`, `vdk_state_set`,
  `vdk_state_versi`, `vdk_state_ikat`, `vdk_state_jumlah_ikat`.
- Update/render: `vdk_update_dirty_count`, `vdk_update_ambil`,
  `vdk_update_tandai`, `vdk_update_selesaikan`, `vdk_app_render`,
  `vdk_app_jumlah_frame`, `vdk_app_pixel_buffer`.

Sebagian besar API memakai `angka` sebagai handle/pointer dan kode hasil.
Pembuatan aplikasi menerima kapasitas komponen/state/dependensi/resource dan
ukuran canvas. Batas aktual: komponen 1–512, state 1–4096, binding 1–8192,
resource 1–32, dimensi canvas sampai 4096 per sisi dan maksimal 4.194.304
pixel. Komponen hanya menerima jenis 1–8 dan tema 0–1.

Error runtime disimpan sebagai kode pada konteks aplikasi; kode yang
digunakan mencakup transisi lifecycle tidak sah, pemakaian resource tidak
sah, komponen tidak sah/kapasitas penuh, geometri tidak sah, dan kegagalan
render. API `vdk_app_galat_terakhir` dan `vdk_app_bersihkan_galat` membolehkan
pemanggil membaca dan menghapus kode terakhir. Ini bukan exception atau
mekanisme propagasi stack error.

## Fitur dan bukti

| Fitur | Status | Bukti |
|---|---|---|
| Inisialisasi konteks aplikasi, tabel bounded, canvas | **IMPLEMENTED** | `runtime_core.vu`: `vdk_app_buat` memvalidasi kapasitas, mengalokasikan pool, menyiapkan tabel dan membuat canvas Berry; tes APP-01/02. |
| Lifecycle aplikasi | **IMPLEMENTED** | `runtime_core.vu`: `vdk_app_mulai/jeda/lanjutkan/hentikan` memakai `sh_boleh_transisi` dari `stdlib/apk/siklus_hidup.vu`; tes menolak transisi awal yang tak sah dan menguji mulai-jeda-lanjut-henti. |
| Error runtime terstruktur | **PARTIAL** | Error-code terakhir dapat dibaca/dikosongkan, tetapi tidak ada exception, callback error, atau propagasi otomatis; tes APP-03, COMP-02, STATE-02. |
| Kepemilikan dan cleanup resource | **IMPLEMENTED** dalam model yang didukung | `runtime_core.vu`: overlap ditolak, resource terdaftar dilepas, canvas ditutup, pool dibebaskan; tes APP-04/05/06 dan cleanup renderer. Bukan sistem ownership bertipe dari compiler. |
| Registry dan ID komponen | **IMPLEMENTED** | `component.vu`: ID monotonik, validasi jenis/geometri/kapasitas; tes COMP-01/02. |
| Parent-child dan penghapusan subtree | **IMPLEMENTED** | `component.vu`: linked-list child/sibling dan `vdk_component_hapus`; tes COMP-01/03 memeriksa parent, sibling, dan status subtree setelah hapus. |
| Lifecycle komponen | **PARTIAL** | Status komponen diubah saat aplikasi mulai/jeda/henti dan penghapusan menandai subtree ditutup; tidak ada hook/callback lifecycle untuk kode aplikasi. Bukti: `component.vu`, tes COMP-03. |
| Penyimpanan, pembacaan, versi, perubahan state | **IMPLEMENTED** untuk angka | `state.vu`: nilai angka dan versi berubah hanya bila nilai berubah; tes STATE-01 memeriksa pembacaan, versi, dan no-op untuk nilai sama. |
| Dependensi state dan invalidation | **PARTIAL** | `vdk_state_ikat` secara eksplisit menghubungkan state dengan komponen dan `vdk_state_set` menandai komponen kotor; binding ganda dideduplikasi dan dibersihkan saat komponen dihapus. Tidak ada pelacakan dependensi otomatis ketika state dibaca. Bukti: `state.vu`, tes STATE-01/03. |
| Update scheduling | **PARTIAL** | `update.vu` memilih komponen aktif yang dirty dan deduplikasi melalui flag; tes UPDATE-01. Renderer saat ini tetap menggambar ulang seluruh scene aktif ketika ada dirty state. |
| Integrasi state → software renderer | **IMPLEMENTED** untuk demonstrasi terbatas | `renderer.vu` memakai canvas Berry; tes RENDER-01 membuktikan perubahan state mengganti nilai pixel buffer dan frame bertambah. |
| Renderer UI umum | **PARTIAL** | Renderer menggambar latar, rounded rectangle per komponen aktif, dan swatch warna dari state angka; tidak merender teks, gambar, layout tree, clipping, atau widget semantik. Bukti: `renderer.vu`. |
| Eksekusi lifecycle UI dari AST/compiler | **MISSING** pada integrasi yang dibuktikan | Modul berhasil diimpor/dikompilasi melalui CLI, tetapi tidak ditemukan bukti bahwa compiler mengubah source UI menjadi pemanggilan runtime/component otomatis atau event loop aplikasi. |
| Android Surface, input, dan GPU | **BLOCKED / belum terintegrasi** | Runtime menggunakan `stdlib/berry/kanvas_gambar.vu` (CPU pixel buffer). Tidak ada jalur pada modul baru ke Android Surface, GLES/Vulkan, touch, keyboard, atau event native; belum diuji pada perangkat. |

## Hasil pengujian

Semua perintah dijalankan pada host x86_64. Baseline diambil sebelum
perubahan kode; regression dijalankan kembali setelah patch runtime/resource
terakhir.

| Pemeriksaan | Hasil |
|---|---|
| Baseline sebelum implementasi: `./bin/br uji` | 47 lulus, 0 gagal. |
| Tes fokus: `sh uji/vdk_core_runtime.sh` | 14 kelompok pemeriksaan runtime lulus: inisialisasi/lifecycle/resource, component tree, state/binding, update, dan software render. Runner melaporkan `ELF_X86_64:ok`. |
| Regresi workspace setelah implementasi: `./bin/br uji` | 48 lulus, 0 gagal (`ringkas:48:0`). Test `uji/tes_vdk_core_runtime.vu` menjalankan harness runtime sebagai bagian suite. |
| Smoke build dan eksekusi facade | `./bin/br bangun` berhasil; `./hasil/app` mencetak `VDK_IMPORT_OK`. Ini memverifikasi import/compile/eksekusi host, bukan APK atau eksekusi aplikasi UI penuh. |
| `git diff --check` | Lulus, tidak ada whitespace error. |
| ARM64 | Tidak dijalankan. Tidak ada hasil runtime ARM64 yang dapat diklaim. |
| Android/APK/perangkat nyata | Tidak dijalankan dan tidak dibuktikan oleh tes ini. |

## Keterbatasan dan risiko teknis

1. **API pointer numerik.** Handle dan pointer direpresentasikan sebagai
   `angka`; jaminan tipe/ownership tidak diberikan compiler. Kapasitas bounded
   mengurangi ekspansi tak terbatas, tetapi caller tetap bertanggung jawab
   atas validitas masa hidup pointer.
2. **State bukan reactive tracking otomatis.** Hanya state numerik yang
   disimpan. Pengembang harus memanggil `vdk_state_ikat`; tidak ada dependency
   capture, subscription berdasarkan pembacaan, atau state bertipe/struktur.
3. **Update kasar.** Dirty flag mencegah pekerjaan saat tidak berubah dan
   pemilihan update mengembalikan komponen aktif satu per satu. Namun frame
   render membersihkan canvas dan menggambar ulang semua komponen aktif, bukan
   dirty region atau subtree saja.
4. **Komponen masih model geometris.** Data tree berisi jenis, bounds, tema,
   dan satu state visual; tidak ada slot props generik, konten teks/gambar,
   deklarasi komponen pengguna, atau callback lifecycle.
5. **Tidak ada loop aplikasi interaktif.** Core API dapat dipanggil dan diuji,
   tetapi belum ada bukti integrasi ke event loop compiler/AST atau eksekusi
   otomatis aplikasi UI.
6. **Native boundary belum ada.** Software canvas berjalan di CPU; Android
   Surface, GLES/Vulkan, native input, lifecycle Activity, storage, dan
   permission tidak termasuk implementasi ini.
7. **Performa/memori belum diukur.** Tidak tersedia benchmark startup,
   rendering, dispatch, CPU/GPU, RAM, APK size, atau binary size. Hasil smoke
   build bukan benchmark dan ukuran host executable bukan ukuran APK.
8. **Platform belum divalidasi luas.** Tes berfokus pada x86_64; perilaku
   ARM64 dan perangkat Android tetap perlu dibuktikan.

## Rekomendasi pengembangan

### Modul pertama Fase 2

Mulai dari modul event dispatcher di UI Kit yang memakai component ID dan
geometri yang telah ada, dengan kontrak eksplisit untuk registrasi callback,
dispatch deterministik, dan error. Sebelum menambah gesture kompleks, uji
event sintetis pada host dan pastikan callback dapat mengubah state, menandai
komponen dirty, lalu menghasilkan pixel buffer baru lewat renderer saat ini.
Setelah itu, sambungkan sumber touch native sebagai adapter terpisah; jangan
menganggap jalur Android tersedia sebelum diuji.

### Urutan kerja lanjutan

1. **Fase 2 — Interactive Engine:** event/callback dan dispatch dahulu,
   kemudian hit-test, touch/gesture, focus, dan input teks/keyboard melalui
   adapter platform. Tegaskan aturan propagation dan lifecycle callback.
2. **Fase 3 — Layout & Component Engine:** definisikan kontrak komponen/props,
   layout tree, typography, gambar, clipping, scrolling, dan komponen
   interaktif; pertahankan renderer Berry sebagai backend software pengujian.
3. **Fase 4 — Native Rendering Engine:** ukur baseline CPU dan alokasi,
   tambahkan invalidation yang lebih granular, lalu adapter GPU dengan
   software fallback. Klaim GLES/Vulkan hanya setelah output diverifikasi.
4. **Fase 5 — Android Native Services:** bangun adapter dan tes untuk lifecycle
   Activity, density/orientasi, storage, keyboard, notifications, permissions,
   serta native system services.
5. **Fase 6 — Developer API:** navigation/routing, API publik stabil,
   dokumentasi kontrak, dan tooling setelah runtime/interaksi tervalidasi.
6. **Fase 7 — Validation & Release:** benchmark terukur, tes ARM64 dan
   x86_64, perangkat Android nyata, kompatibilitas, stabilitas, signing, dan
   APK release.

Fase 1 belum membuktikan framework native interaktif secara menyeluruh.
Rekomendasi ini tidak memulai Fase 2; implementasi berikutnya memerlukan
persetujuan eksplisit pengguna.
