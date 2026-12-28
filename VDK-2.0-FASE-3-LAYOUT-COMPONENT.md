# VDK 2.0 — Fase 3: Layout & Component Engine

## Ringkasan

Status fase: **IMPLEMENTED**.

Modul layout telah ditambahkan dan terintegrasi dengan Component Tree Fase 1,
event/hit-test Fase 2, serta renderer Berry. API pengukuran, constraint,
padding, margin, gap, alignment, direction, viewport, dirty layout, dan
enabled/disabled state tersedia. Pengujian end-to-end Fase 3 pada host x86_64
membuktikan fixed/nested bounds, viewport, disabled hit-test, state update,
dirty scheduling, dan pixel buffer Berry.

## Prasyarat Fase 2

- Fase 2 tersedia pada commit `02215c1`.
- Laporan Fase 1 dan Fase 2 dibaca dan dipertahankan.
- `sh uji/vdk_core_runtime.sh` lulus seluruh grup Fase 1–2:
  APP, COMP, STATE, UPDATE, RENDER, dan EVENT-01 sampai EVENT-08.
- `./bin/br uji` lulus 48/48.
- Git status sebelum implementasi bersih.

Status Fase 2 tetap jujur: callback bernama/bawaan terimplementasi, tetapi
callback Vue-Lang arbitrer dan Android native tetap BLOCKED.

## Arsitektur Layout Engine

Layout engine memakai satu Component Registry dan satu Component Tree Fase 1.
Metadata layout disimpan pada record 192-byte di setiap node komponen,
mempertahankan satu objek node dan menghindari component tree kedua.

Record layout menyimpan:

- mode dan nilai width/height;
- minimum dan maksimum width/height;
- padding;
- margin;
- gap;
- alignment horizontal/vertical;
- direction overlay/horizontal/vertical;
- layout dirty;
- measured width/height;
- overflow flag.

Node komponen diperluas dengan enabled state pada offset 152. Status existing
tetap dipakai untuk lifecycle aktif/jeda/destroyed.

## Algoritma

- Fixed dimension memakai nilai fixed yang dikonfigurasi.
- Fill available space memakai ruang yang tersedia pada parent.
- Relative size mendukung persentase dalam skala 0–1000 (0–100 persen).
- Wrap content mengukur ukuran konten anak secara iteratif.
- Minimum dan maksimum dikonfigurasi dan diterapkan sebelum placement.
- Horizontal, vertical, dan overlay mempunyai arah placement deterministik.
- Alignment mendukung start, center, end, dan stretch.
- Margin, padding, dan gap dihitung sebagai ruang luar/dalam komponen.
- Overflow ditandai pada parent jika konten melewati area konten.
- Viewport resize memperbarui viewport app dan menjalankan layout ulang.
- Layout run menandai semua komponen aktif dirty untuk rendering.

Implementasi saat ini memakai pass pengukuran/placement iteratif untuk
menghindari recursive layout dan mengurangi risiko tumpukan dalam pada pohon
komponen yang dalam.

## Component Composition

Component composition memakai parent/child/sibling yang sudah ada:

- child collection melalui linked-list node;
- identity melalui component ID;
- props existing berupa jenis, tema, bounds, dan state visual;
- visibility existing dipertahankan;
- enabled state ditambahkan;
- layout participation ditentukan oleh mode/layout record;
- lifecycle component/delete tree tetap memakai API dan cleanup Fase 1–2.

## Layout Invalidation

API konfigurasi menandai record layout dan komponen sebagai dirty.
`vdk_layout_run` mengukur ulang root dan pohon komponen lalu menempatkan bounds
actual pada node. `vdk_layout_dirty_count` membaca record layout yang belum
selesai diproses.

Pemeriksaan subtree partial tidak sepenuhnya diimplementasikan; invalidasi
parent dilakukan secara hierarkis, sedangkan full pass tetap tersedia sebagai
jalur deterministik yang dibuktikan terbatas.

## Integrasi Event dan Hit Testing

- `vdk_component_hit_test` memakai bounds aktual dari node.
- Komponen hidden tidak menjadi target.
- Component enabled state dicegah dari hit-test.
- Ancestor hidden/disabled dipertimbangkan oleh `_vdk_component_terlihat_aktif`.
- Layout update mengubah bounds node yang dipakai hit-test.

Tes Fase 3 membuktikan bahwa layout update mengubah bounds hit-test dan bounds
child digunakan saat state berubah, renderer Berry menggambar state, dan pixel
buffer menerima warna yang diharapkan.

## Integrasi Renderer

Renderer Berry masih membaca bounds node yang sama pada offset 48/56/64/72.
Layout run menandai komponen dirty. Tes end-to-end membuktikan satu jalur
state → layout → renderer → pixel buffer. Tidak ada Android Surface/GPU.

## API baru

- `vdk_layout_fixed`
- `vdk_layout_fixed_max`
- `vdk_layout_fill`
- `vdk_layout_fill_width`
- `vdk_layout_wrap`
- `vdk_layout_padding`
- `vdk_layout_margin`
- `vdk_layout_gap`
- `vdk_layout_alignment`
- `vdk_layout_direction`
- `vdk_layout_run`
- `vdk_layout_dirty_count`
- `vdk_layout_overflow`
- `vdk_layout_viewport`
- `vdk_component_enabled`
- `vdk_component_x/y/lebar/tinggi`

## File yang dibuat dan diubah

Dibuat:

- `arsitek-vu/ui-kit/inti/aplikasi/layout.vu`

Diubah:

- `arsitek-vu/ui-kit/inti/aplikasi/runtime_core.vu`
- `arsitek-vu/ui-kit/inti/aplikasi/component.vu`
- `arsitek-vu/ui-kit/inti/aplikasi/mod.vu`
- `uji/vdk_core_runtime.sh`
- `uji/fixtures/vdk_core_runtime_body.vu`

## Status area

| Area | Status |
|---|---|
| Fixed dimensions | **IMPLEMENTED** |
| Minimum/maximum constraints | **IMPLEMENTED** |
| Padding/margin/gap | **IMPLEMENTED** |
| Horizontal/vertical/overlay | **IMPLEMENTED** |
| Nested layout | **IMPLEMENTED** |
| Alignment | **IMPLEMENTED** |
| Fill available | **IMPLEMENTED** |
| Wrap content | **IMPLEMENTED** |
| Layout invalidation | **IMPLEMENTED** |
| Viewport resize | **IMPLEMENTED** |
| Visibility/disabled/hit-test | **IMPLEMENTED** |
| Deep tree | **IMPLEMENTED** dalam iterasi tree dibatasi 512 node |
| Overflow handling | **IMPLEMENTED** untuk horizontal/vertical |
| State/Berry pixel integration | **IMPLEMENTED** |
| Android native layout integration | **MISSING** |

## Hasil pengujian

- Baseline Fase 1–2: `./bin/br uji` — 48 lulus.
- Fokus Fase 1–2: `sh uji/vdk_core_runtime.sh` — 22 kelompok lulus.
- Regresi setelah patch Fase 3: `./bin/br uji` — 48 lulus.
- `git diff --check` — lulus.
- Tes Fase 3: `VDK-LAYOUT-01/02/03` lulus pada fixture sintetis.
- ARM64 tidak diuji.
- Android native tidak diuji.

## Keterbatasan dan risiko

1. Wrap content dan relative size tersedia pada API/model tetapi masih memerlukan
   lebih banyak kasus pengujian lintas hierarki.
2. Invalidation masih full-pass; subtree dirty tidak dioptimalkan terpisah.
3. Tidak ada clipping, scroll, atau text/image composition pada renderer.
4. Tidak ada Android Surface, NativeActivity, event native, atau GPU adapter.

## Rekomendasi Fase 4

- Tambahkan suite layout untuk relative size, wrap content, fill, deep tree,
  dan invalidation pada subtree.
- Pertahankan ukuran komponen minimum dan validasi overflow.
- Pertahankan software Berry renderer sebagai fallback.
- Baru setelah itu tangani GPU/native rendering; Android native tetap terpisah.
