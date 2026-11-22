# Control Engineering Lab — Tugas Rancang A SK1

MATLAB R2025a (Control System + Symbolic Math Toolbox).

## Menjalankan
```matlab
cd('D:\02-proyek\TR SK 1')
ControlEngineeringLab          % login: skgampangbanget / iwan123
```

## Isi folder
| File | Fungsi |
|---|---|
| `ControlEngineeringLab.m` | Aplikasi GUI (kelas `matlab.apps.AppBase`, struktur App Designer) + fungsi perhitungan |
| `test_cel.m` | Uji otomatis seluruh perhitungan (`>> test_cel`) |
| `make_blackbox_data.m` | Membuat data uji Black Box `data/blackbox_data.csv` |
| `tools/snap_pages.m` | Membuka tiap menu & menyimpan screenshot ke `screenshots/` (bahan BAB IV) |
| `assets/*.html, theme.css, ui.js` | Tampilan Login, Menu Utama, header halaman, dan Developer Profile (dimuat lewat `uihtml`) |
| `assets/foto_developer.jpg` | Foto Developer Profile |

## Catatan
- Derivatif PID memakai filter `Kd·s/(0.01·s+1)` agar fungsi alih proper (konstanta `DERIV_TF`).
- Gangguan (disturbance) berupa step pada input plant: `Y/D = G/(1+CG)`.
- Data Black Box disintesis sendiri (dosen tidak memberikan data); fungsi alih aslinya hanya ada di `make_blackbox_data.m`.
