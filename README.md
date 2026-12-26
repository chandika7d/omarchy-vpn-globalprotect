# GlobalProtect VPN untuk Omarchy — widget bar + CLI

Palo Alto GlobalProtect dijalankan dengan **gpclient**
([GlobalProtect-openconnect](https://github.com/yuezk/GlobalProtect-openconnect), image
`yuezk/globalprotect-openconnect`) di dalam container Docker, dikendalikan dari bar Omarchy
(widget `chandika.globalprotect`) atau dari terminal (`globalprotect <perintah>`).

Tunnel **dikurung di container**. Host hanya mengambil *route* dan *DNS* yang dipilih
(`globalprotect sync`, tabel routing 231) — internet lokal tetap lewat jaringan biasa. Ini bedanya
dengan `gpclient`/`openconnect` langsung di laptop: gateway GlobalProtect biasanya push *full-tunnel*
+ DNS, sehingga semua browsing jadi lemot.

```
┌──────────── host (Omarchy) ──────────────┐        ┌──── container (docker) ────┐
│ bar widget ──► ~/.local/bin/globalprotect │ ─────► │ gpclient (tun0)            │
│ route tabel 231 + DNS ~domain ◄── sync ───│ ◄────── │ full-tunnel dari gateway   │
└──────────────────────────────────────────┘        └────────────────────────────┘
```

| Komponen | Letak |
|---|---|
| Widget bar (QML) | `~/.config/omarchy/plugins/chandika.globalprotect/` — root repo ini |
| CLI | `~/.local/bin/globalprotect` |
| Config default (non-rahasia) + `.env` (rahasia) | `~/.config/globalprotect/` |
| Image lokal | `local/globalprotect-openconnect:<tag>` — dibuat dari `Dockerfile` saat `start` pertama |
| Helper root (route/DNS) | `/usr/local/bin/easyconnect-sync` + sudoers `/etc/sudoers.d/easyconnect` — **sama dengan EasyConnect** |
| Cookie cache / sesi | `~/.gpdata/` |

Repo yang saudara: [omarchy-vpn-easyconnect](https://github.com/chandika7d/omarchy-vpn-easyconnect).
Keduanya bisa terpasang berdampingan (tabel routing 230 dan 231, state helper per tabel).

## Syarat

- **Omarchy 4.x** (shell Quickshell).
- **Docker** tanpa sudo — setup memasukkan user ke grup `docker` (lihat [Keamanan](#keamanan)).
- `python3`, `iproute2`, `systemd-resolved`, `sudo` — bawaan Omarchy.
- Akun GlobalProtect: portal (`https://…`), user, password. Login otomatis hanya untuk auth
  user+password; SSO/SAML/MFA interaktif belum didukung (lihat [Batasan](#batasan)).

## Pasang

### 1. Widget ke bar

```bash
omarchy plugin add https://github.com/chandika7d/omarchy-vpn-globalprotect --enable
```

`--enable` langsung menaruh ikonnya di bar (sebelah `omarchy.network`). Tanpa `--enable`:

```bash
omarchy bar put chandika.globalprotect --after omarchy.network
```

> Pasang manual: `git clone https://github.com/chandika7d/omarchy-vpn-globalprotect`, lalu salin
> `manifest.json`, `BarWidget.qml`, dan `i18n/` ke `~/.config/omarchy/plugins/chandika.globalprotect/`.

### 2. CLI + config (tanpa root)

```bash
bash ~/.config/omarchy/plugins/chandika.globalprotect/install.sh
```

Memasang `~/.local/bin/globalprotect`, file config ke `~/.config/globalprotect/`, dan **membuat
`.env` dari `.env.example` kalau belum ada** (chmod 600). Aman dijalankan ulang; `.env` yang sudah ada
tidak pernah disentuh, `config` lokal yang berbeda di-backup dulu.

### 3. Isi kredensial

```bash
globalprotect edit
```

Minimal:

```ini
GP_PORTAL=https://gp.perusahaan.co.id
GP_USER=nama.anda
GP_PASSWORD=***
GP_DOMAINS=corp.perusahaan.co.id    # domain private yang DNS-nya lewat VPN; kosong = hanya route
```

**Baris kosong menimpa nilai di `config`** — hapus baris yang tidak kamu isi. Seluruh kunci
(`GP_HIP`, `GP_EXTRA_OPTS`, `GP_EXTRA_ROUTES`, …): lihat [`.env.example`](files/config/.env.example).

### 4. Bagian yang butuh root (sekali)

```bash
globalprotect setup
```

Meminta password (sudo di terminal, dialog Omarchy kalau tidak): user masuk grup `docker`, helper
`easyconnect-sync` dipasang ke `/usr/local/bin`, aturan sudoers NOPASSWD khusus helper itu.
Sudah pernah `easyconnect setup`? Aman dijalankan lagi — bagian yang sudah ada dilewati.

### 5. Reboot, lalu nyalakan

```bash
# REBOOT — grup docker baru aktif di sesi baru
globalprotect start        # build image ±1 menit saat pertama kali → login otomatis → tersambung (<50 dtk)
globalprotect status
```

Begitu `status` bilang tersambung, widget memanggil `sync` otomatis (bisa dimatikan di pengaturan widget).

## Pakai

```
globalprotect build                   build image lokal (base yuezk/globalprotect-openconnect + iptables)
globalprotect start | stop | restart  nyalakan / matikan (login otomatis dari .env, cookie cache di ~/.gpdata)
globalprotect status [--json]         status: container, tunnel, route, DNS (dibaca widget bar)
globalprotect sync | unsync           pasang / lepas route + DNS VPN di host (helper root, tanpa password)
globalprotect routes                  route, rule & DNS yang dipasang di host
globalprotect log [-f] [-a]           log container (-a = mentah)
globalprotect logs                    buka terminal baru yang mengikuti log
globalprotect edit                    buka ~/.config/globalprotect/.env
globalprotect setup                   SEKALI, butuh password: grup docker, helper root + sudoers
globalprotect compose ...             akses docker compose langsung
```

Di bar:

| Klik | Aksi |
|---|---|
| Kiri | popup status: Start / Stop / Sync routes / Log / Refresh |
| Kanan | start / stop cepat |

Ikon `󰒝` redup = mati · `󰒝` merah = sedang menyambung · `󰕥` = tersambung · `󰒝` dengan tanda seru =
login ditolak (fail-safe menghentikan container sebelum mengulang).

Pengaturan widget: `autoSync` (on), `pollIntervalSec` (5), `showLabel` (off). Widget tidak menjalankan
timer/proses apa pun saat VPN mati.

## Config

| File | Isi |
|---|---|
| `~/.config/globalprotect/config` | Default non-rahasia: `GP_HIP`, `GP_IFACE`, tabel/prioritas route, `GP_DNS_ALL=0`, dll. |
| `~/.config/globalprotect/.env` | **Rahasia + override**: portal, user, password, domain/DNS, route tambahan. chmod 600. Jangan pernah disalin ke backup/vault. |

| Kunci (`.env`) | Keterangan |
|---|---|
| `GP_PORTAL` | URL portal (`https://gp.perusahaan.co.id`). Kalau servernya *gateway*, tambah `--as-gateway` di `GP_EXTRA_OPTS`. |
| `GP_USER`, `GP_PASSWORD` | Kredensial. Password dikirim ke container lewat stdin, bukan argumen proses. |
| `GP_HIP` | `1` kalau gateway menolak koneksi tanpa laporan HIP (*connectivity limited*). |
| `GP_DOMAINS` | Domain private yang di-resolve lewat DNS VPN, pisah spasi. Kosong = DNS host tidak disentuh. |
| `GP_DNS` | IP DNS VPN. Kosong = dibaca dari log gpclient (`VPN DNS: …`). |
| `GP_EXTRA_ROUTES` | CIDR tambahan yang dipaksa lewat VPN (berguna kalau gateway full-tunnel dan kamu hanya mau range private). |
| `GP_ALLOW_DEFAULT` | `1` = ikuti `0.0.0.0/1` + `128.0.0.0/1` (full-tunnel) di host. |
| `GP_DNS_ALL` | `1` = SEMUA DNS host lewat VPN. **Berbahaya** — watchdog melepasnya kalau DNS VPN berhenti menjawab. |
| `GP_EXTRA_OPTS` | Opsi `gpclient connect` tambahan (`--as-gateway`, `-g <gateway>`, `--browser manual`, …). |
| `GP_BASE_TAG` | Tag image dasar (default `latest`). |

## Cara kerja

- Image lokal = image resmi + `iptables` (MASQUERADE host→tunnel) + `entrypoint.sh` yang menjalankan
  `gpclient connect $GP_PORTAL -u $GP_USER --auto-gateway --cookie-cache --disable-ipv6 -i tun0
  --passwd-on-stdin` (password dari env lewat stdin).
- `--cookie-cache` menyimpan sesi di `~/.gpdata` → start berikutnya tidak login ulang selama cookie valid.
- Route host diambil dari `/proc/net/route` container; prefix `0.0.0.0/0` dan `/1` (full-tunnel) dilewati.
- DNS VPN tidak ada di resolv.conf container dan server tidak mengirim split-DNS → dibaca dari log
  gpclient (`VPN DNS: …`, `VPN search domains: …`), lalu `systemd-resolved` diarahkan `~domain` →
  DNS itu. Sync dua tahap: route dulu, DNS setelah resolver VPN terbukti menjawab (`dns-probe.py`).
- Fail-safe: `start`/`status` mendeteksi log penolakan login → container dihentikan sebelum mengulang
  (anti brute-force lock). Alasan ditampilkan widget.
- Self-healing: tunnel hilang → route/DNS lama dilepas otomatis.
- MAC container di-pin (`02:42:ac:15:00:02`): HIP/identitas perangkat terikat MAC.

## Troubleshooting

| Gejala | Artinya | Yang dilakukan |
|---|---|---|
| Widget *perlu setup* / `error: docker unreachable` | grup `docker` belum aktif di sesi ini | `globalprotect setup`, lalu **reboot** |
| `connectivity limited` / terputus setelah login | gateway mewajibkan HIP | `GP_HIP=1` di `.env`, `globalprotect restart` |
| Login ditolak (ikon seru) | user/password salah, atau portal minta SAML/MFA | cek `.env`; kalau portal SSO — lihat [Batasan](#batasan) |
| Nama internal tidak resolve padahal tersambung | `GP_DOMAINS` kosong / DNS VPN tidak terbaca | `globalprotect routes`; isi `GP_DOMAINS` (+ `GP_DNS` bila tahu), `globalprotect sync` |
| Hanya range private yang ingin lewat VPN | gateway full-tunnel | `GP_EXTRA_ROUTES="10.0.0.0/8"` + range internal kantor kamu (kutip bila beberapa; jangan `192.168.0.0/16` = LAN, jangan `172.17–20/16` = Docker) |
| Internet host matis saat VPN nyala | DNS/route salah pasang | `globalprotect unsync` SEGERA, baru diagnosis |
| Build gagal saat `start` | base image tidak bisa ditarik / tag salah | `globalprotect build` untuk lihat error; `GP_BASE_TAG` di `.env` |

## Batasan

- **SSO/SAML/MFA interaktif** belum dibungkus CLI: gpclient perlu `--browser manual` + cookie
  (`gpauth`) — lihat `gpclient connect --help`. Login otomatis hanya untuk user+password. Kalau 2FA
  meminta kode setiap kali, start otomatis tidak bisa.
- Server *gateway* (bukan portal) belum diuji; coba `--as-gateway` di `GP_EXTRA_OPTS`.

## Keamanan

- **Docker tanpa sudo = grup `docker` = akses root tanpa password.** Konsekuensi yang disadari;
  bawaan Omarchy menutupnya. Jangan pasang kalau tidak mau ini.
- Helper root hanya menerima `apply <file>` / `clear <tabel>` dengan input tervalidasi regex; sudoers
  hanya untuk helper itu.
- Password ke container lewat stdin; `.env` chmod 600; cookie cache di `~/.gpdata` (jangan disalin ke
  backup/vault). Tidak ada port yang dibuka container.

## Lepas

```bash
globalprotect stop
omarchy plugin remove chandika.globalprotect --yes
rm -f ~/.local/bin/globalprotect
rm -rf ~/.config/globalprotect ~/.gpdata     # .env ikut hilang — simpan dulu kalau masih perlu
# bagian root (kalau EasyConnect tidak juga terpasang):
sudo rm -f /usr/local/bin/easyconnect-sync /etc/sudoers.d/easyconnect
sudo gpasswd -d "$USER" docker               # hanya kalau tidak ada lagi yang memakai Docker tanpa sudo
docker image ls 'local/globalprotect-openconnect' -q | xargs -r docker image rm   # image lokal
```

## Untuk maintainer

```
.
├── manifest.json  BarWidget.qml  i18n/   ← widget (root repo = yang dibaca `omarchy plugin add`)
├── preview.png                              ← gambar kartu di marketplace plugins.omarchy.org
├── .qmllint.ini  lint.sh                    ← kebijakan qmllint milik shell + runner (0 error/0 warning)
├── install.sh                               ← pasang CLI + config (tanpa root)
├── sync.sh                                  ← tarik ulang dari mesin pengembang ke repo (tanpa .env)
└── files/
    ├── bin/globalprotect
    └── config/{config,.env.example,compose.yaml,Dockerfile,entrypoint.sh,*.py,easyconnect-sync,setup-root.sh}
```

Setelah mengubah sesuatu di mesin pengembang (`~/.config/globalprotect`, `~/.local/bin/globalprotect`,
widget), jalankan `./sync.sh`, periksa `git diff` (tidak boleh ada `.env`, IP publik, atau nama klien),
lalu commit. Widget mendukung bar vertikal (`root.vertical`): label teks dimatikan di bar kiri/kanan,
ikon tetap; ukuran sumbu tipis diambil `WidgetButton` dari `barSize` dan popup ditambatkan `PopupCard`
ke sisi bar. Cek QML dengan `./lint.sh` — `qmllint -I "$OMARCHY_PATH/shell" *.qml` saja tidak bisa
me-resolve modul `qs.*` untuk plugin di luar pohon shell (pemetaan itu hanya ada di runtime Quickshell).
`easyconnect-sync` dan `setup-root.sh` adalah salinan dari repo EasyConnect — kalau helper
berubah, perbarui keduanya. Pengguna lain memperbarui dengan `omarchy plugin update
chandika.globalprotect` lalu `install.sh` lagi.

## Lisensi

MIT. gpclient/GlobalProtect-openconnect punya lisensinya sendiri (image `yuezk/globalprotect-openconnect`).
