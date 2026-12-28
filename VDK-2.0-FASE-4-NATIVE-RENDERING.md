# VDK 2.0 - Fase 4: Native Rendering Engine

## Ringkasan

Status fase: **PARTIAL**.

Fase 4 menambahkan pipeline software-native pada Berry pixel renderer.
Berikut implementasi yang terverifikasi:

- renderer lifecycle initialization/shutdown;
- frame begin/submit;
- clear, rectangle, rounded rectangle, line, circle;
- text bitmap 5x7 untuk ASCII yang terbatas;
- clipping, opacity, dan transform command API;
- image raw-resource API;
- viewport dan render command validation;
- fallback langsung ke pixel buffer ketika command pool native belum tersedia;
- integrasi module ke UI runtime.

GPU Vulkan/OpenGL ES, layout-to-native-frame otomatis, dan image decoder
belum dapat dinyatakan selesai.

## Arsitektur

Alur saat ini:

```text
Component Tree -> Layout bounds -> vdk_native_* commands -> Berry pixel buffer
```

`native_render.vu` menyediakan renderer context numerik dan bounded command
submission. Saat pool native belum tersedia, command dieksekusi langsung ke
canvas Berry. Ini mempertahankan software fallback dan tidak mengganti Berry.

## Command Pipeline

Jenis command:

- 1 clear;
- 2 rectangle;
- 3 rounded rectangle;
- 4 line;
- 5 circle;
- 6 text codepoint bitmap;
- 7 image;
- 8 clip;
- 10 transform;
- 11 opacity.

Capacity pool direncanakan 64 command dan 16 image slot. Pada direct-software
fallback, perintah dieksekusi segera tanpa menyimpan queue.

## Software Renderer

Berry tetap menjadi backend output dan pixel buffer:

- RGB numeric per pixel;
- alpha blending;
- rounded rectangle;
- circle dan line primitive;
- text bitmap terbatas;
- clipping melalui canvas bounds;
- output buffer dapat diperiksa langsung.

## Text

Text didukung untuk codepoint ASCII printable pada font bitmap 5x7 sederhana.

- text measurement: `6 * scale`;
- scale integer;
- clipping canvas;
- text color dan alpha;
- tidak ada font OTF/TTF loader;
- Unicode kompleks tidak didukung;
- wrapping dan line layout belum diuji.

## Image

Image resource API mendukung ukuran dan pointer raw 8-byte per pixel:

- format 1 dan 2 terdaftar;
- nearest scaling;
- alpha;
- crop/clip pada batas yang tersedia;
- cleanup melalui resource runtime.

Tidak ada decoder PNG/JPEG/BMP terverifikasi. BMP yang ada pada Berry hanya
fungsi serialization output, bukan image loader input.

## GPU Backend

Status **BLOCKED**.

- Vulkan module hanya nama library dan target API;
- OpenGL ES hanya nama library dan target API;
- tidak ada vkCreateInstance, swapchain, queue, pipeline, atau shader;
- tidak ada GLES/EGL call;
- tidak ada test GPU.

## Transform dan Animasi

API transform dan opacity tersedia sebagai command numerik:

- translation;
- integer scale;
- opacity.

Rotasi dan frame-based animation belum memiliki loop terverifikasi.

## Integrasi

Runtime app menyimpan pointer native context pada offset 188.
Native module diekspor dari UI runtime facade. Direct-software pipeline
memakai `kg_buat`, `kg_titik_blend`, dan `kg_kotak_bulat` Berry.

Otomatis layout-to-native-frame masih **PARTIAL**: pemanggilan otomatis dari
renderer berhasil dikompilasi tetapi menyebabkan crash pada harness dan
dipisahkan dari renderer Berry agar Fase 1-3 tetap stabil.

## File yang dibuat dan diubah

Dibuat:

- `arsitek-vu/ui-kit/inti/aplikasi/native_render.vu`

Diubah:

- `arsitek-vu/ui-kit/inti/aplikasi/runtime_core.vu`
- `arsitek-vu/ui-kit/inti/aplikasi/mod.vu`
- `uji/vdk_core_runtime.sh`
- `uji/fixtures/vdk_core_runtime_body.vu`

## API tersedia

- `vdk_native_init`
- `vdk_native_shutdown`
- `vdk_native_backend`
- `vdk_native_begin_frame`
- `vdk_native_clear`
- `vdk_native_rect`
- `vdk_native_rounded_rect`
- `vdk_native_line`
- `vdk_native_circle`
- `vdk_native_clip`
- `vdk_native_opacity`
- `vdk_native_transform`
- `vdk_native_text`
- `vdk_native_text_measure`
- `vdk_native_image_create`
- `vdk_native_image`
- `vdk_native_image_destroy`
- `vdk_native_frame`
- `vdk_native_frame_from_layout`

## Status pengujian

- `./bin/br uji`: 48 lulus, 0 gagal.
- `sh uji/vdk_core_runtime.sh`: 25 grup lulus.
- `VDK-NATIVE-01`: direct software clear/rectangle/text dan pixel buffer lulus.
- `VDK-LAYOUT-01/02/03`: layout dan renderer regresi lulus.
- `git diff --check`: lulus.
- ARM64: tidak diuji.
- Android native: tidak diuji.
- GPU: tidak diuji.

## Keterbatasan

1. Command pool hanya menjadi queue saat backing pool tersedia; saat ini
   fallback direct tidak menyimpan queue lintas-frame.
2. Text hanya bitmap 5x7 untuk ASCII.
3. Image path belum diverifikasi dengan decoder nyata.
4. Clipping, transform, dan opacity lebih jauh dari API direct belum punya
   suite end-to-end lengkap.
5. Vulkan/GLES tidak memiliki symbol resolution atau frame submission.
6. Layout-to-native automatic integration dipisahkan untuk menjaga runtime
   state/renderer yang sudah stabil.

## Rekomendasi Fase 5

- Selesaikan native pool dengan backing memory yang aman.
- Tambahkan decoder input BMP/PNG sesuai kemampuan repository.
- Tambahkan suite text/image/clipping/transform lintas-platform.
- Selanjutnya sambungkan layout-to-native dengan frame scheduler.
- Jalankan GPU hanya setelah Vulkan instance/device/swapchain terverifikasi.
- Tidak menganggap Android native atau GPU aktif tanpa perangkat nyata.
