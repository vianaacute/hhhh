# Pemasangan Vue-Lang / VDK di Termux

Dokumen ini menyiapkan pemasangan native Termux tanpa Android SDK atau Gradle.
Script hanya menyalin toolchain Vue-Lang dan membuat symlink ke `$PREFIX/bin`.

## Persyaratan

- Termux F-Droid atau Termux Play release dengan `$PREFIX` aktif.
- ARM64 (direkomendasikan) atau x86_64.
- Perintah dasar Termux: `git`, `sh`, `cp`, `ln`, dan `chmod`.

Untuk Termux baru:

```sh
pkg update
pkg install git
```

## Instalasi dari checkout

```sh
cd /workspaces/hhhh
sh INSTALL_TERMUX.sh
```

Untuk checkout yang dibawa ke Termux:

```sh
cd ~/hhhh
sh INSTALL_TERMUX.sh
```

`INSTALL_TERMUX.sh` memerlukan binary compiler sesuai arsitektur pada
`bin/vue-elf64-*`, lalu memasang:

- Runtime dan standard library ke `$PREFIX/share/vuelang`
- Executable Vue-Lang ke `$PREFIX/bin`
- Peluncur `br` ke `$PREFIX/bin/br`

## Validasi pemasangan

```sh
br diagnosa
br uji
```

Untuk pemasangan tanpa menjalankan regresi:

```sh
sh INSTALL_TERMUX.sh --no-test
```

Untuk memeriksa operasi pemasangan pada host lain:

```sh
sh INSTALL_TERMUX.sh --dry-run
```

## Rebuild backend ARM64

Jika source ARM64 sudah diperbarui dan binary lama perlu diganti:

```sh
sh INSTALL_TERMUX.sh --patch-arm64
```

Script tersebut menjalankan `PATCH_ARM64_TERMUX.sh`, menjalankan arsitektur
ELF AArch64, menyimpan cadangan binary lama di `hasil/`, dan mengganti
compiler/perify secara atomik.

## Batasan

- Pemasangan ini tidak membuktikan APK Android berjalan pada perangkat.
- Pemasangan native Termux dan APK packaging adalah jalur berbeda.
- Source, compiler, dan toolchain ditandai sebagai pemasangan host/native;
  koneksi Android Surface, touch native, lifecycle Activity, dan GPU belum
  terhubung oleh installer ini.
- ARM64 harus diuji dengan eksekusi nyata pada perangkat Android/Termux;
  compile-only belum menjadi bukti runtime.
