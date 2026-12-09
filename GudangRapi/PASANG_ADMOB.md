# Memasang iklan AdMob (Push Box Puzzle)

ID milikmu sudah ada di kode:
- ID aplikasi: `project.godot` -> `[admob]` -> `general/android/app_id`
- ID unit iklan berhadiah: `scripts/ads_admob.src` -> `REAL_REWARDED_ANDROID`
- Build debug otomatis memakai ID uji Google; ID asli hanya dipakai di build rilis.

Yang masih harus dilakukan:
1. Unduh addon dari halaman Releases https://github.com/poingstudios/godot-admob-plugin/releases
   (pilih file zip untuk Godot 4.6 jika ada) lalu letakkan folder `admob` ke `addons/admob/` di repo.
   Workflow GitHub otomatis mengaktifkan Gradle build bila `addons/admob/plugin.cfg` ada.
2. Aktifkan plugin: di project.godot tambahkan `[editor_plugins] enabled=PackedStringArray("res://addons/admob/plugin.cfg")`.
3. Buat unit iklan selingan di AdMob lalu isi `REAL_INTERSTITIAL_ANDROID` (kosong = tidak ada iklan selingan di rilis).
4. Untuk pengguna Eropa, tambahkan formulir persetujuan (UMP) sebelum iklan dimuat.
