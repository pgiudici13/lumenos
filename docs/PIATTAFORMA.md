# Piattaforma

Tre programmi, tre cartelle. Nessuno ha una finestra: due app Android e un servizio senza interfaccia.

| Cartella | Programma | Macchina |
| --- | --- | --- |
| `backend/` | servizio Dart, nessuna UI | macchina virtuale Linux su un mini PC |
| `tablet/` | app Flutter Android, solo interfaccia | tablet ASUS P00C |
| `telefono/` | app Flutter Android, comandi | Samsung Galaxy S26 |

```
tablet  ──┐
          ├── Wi-Fi 192.168.99.0/24 ──►  VM :8080  ──►  bridge Hue, Open-Meteo
telefono ─┘
```

La Raspberry Pi 3B non fa più parte del progetto: è stata sostituita dal mini PC con una macchina virtuale.

## 1. Il backend (VM su mini PC)

| Voce | Valore |
| --- | --- |
| Host | mini PC di famiglia, Linux, sempre acceso |
| Hypervisor | Incus (funziona su x86_64 e su aarch64) |
| Architettura | **da verificare** con `uname -m` dentro la VM |
| Guest | Debian 13 minimale, senza ambiente grafico |
| Risorse | 2 vCPU, 2 GB di RAM, 20 GB di sistema, disco dati separato |
| Servizio | Dart compilato AOT, unità systemd, `Restart=always` |
| Indirizzo | **192.168.99.150**, prenotato per il MAC della VM |
| Nome | `lumenos.local` via Avahi |
| Dati | `/srv/lumenos/` (disco dati), eseguibile in `/opt/lumenos/` |

Proxmox non è una scelta possibile su ARM ed è una complicazione inutile su un mini PC già Linux: si usa solo se l'host è x86_64 e lo si vuole dedicare interamente alle VM.

### 1.1 Creare la VM

Sul mini PC:

```bash
sudo apt update && sudo apt install -y incus
sudo incus admin init --minimal

incus init images:debian/13 lumenos --vm -c limits.cpu=2 -c limits.memory=2GiB
incus config set lumenos volatile.eth0.hwaddr 00:16:3e:99:01:50
incus start lumenos
incus exec lumenos -- bash
```

`aarch64` e `x86_64` si gestiscono allo stesso modo: Incus scarica l'immagine giusta e il firmware UEFI per la VM.

Disco dati (200 GB) dentro la VM:

```bash
incus config device add lumenos dati disk pool=default source=lumenos-dati path=/mnt/dati
```

Dentro la VM, formattare una volta il disco dati e montarlo su `/srv/lumenos` in `/etc/fstab` con `nofail`, così la VM parte anche se il disco non risponde.

### 1.2 Rete

- **Scheda in bridge**, non NAT: il tablet deve raggiungere la VM allo stesso indirizzo della rete `192.168.99.0/24`. Con Incus il bridge `incusbr0` è già collegato alla scheda dell'host.
- **MAC fisso** (`00:16:3e:99:01:50`), poi prenotazione DHCP `.150` nel router. Così l'indirizzo non cambia e tablet e telefono non si riconfigurano.
- **mDNS**: `sudo apt install -y avahi-daemon` nella VM, hostname `lumenos`.
- **Avvertenza Wi-Fi**: se il mini PC è collegato in Wi-Fi invece che con il cavo, il bridge può non far passare il traffico delle VM: gli access point scartano i pacchetti con MAC diverso da quello autenticato. In quel caso serve il cavo, oppure NAT con inoltro di porta — e allora la scoperta automatica non funziona più e resta solo l'indirizzo fisso.

### 1.3 Dentro la VM

```bash
sudo apt update && sudo apt install -y avahi-daemon ca-certificates
sudo adduser --system --group --home /srv/lumenos lumenos
sudo mkdir -p /srv/lumenos/{config,cache,musica} /opt/lumenos
sudo chown -R lumenos:lumenos /srv/lumenos
sudo timedatectl set-timezone UTC        # il fuso di Roma sta nel codice
```

`/etc/systemd/system/lumenos.service`:

```ini
[Unit]
Description=LumenOS brain
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=lumenos
Group=lumenos
WorkingDirectory=/opt/lumenos
ExecStart=/opt/lumenos/lumenos --config /srv/lumenos/config/config.json
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
```

```bash
sudo systemctl daemon-reload && sudo systemctl enable --now lumenos
journalctl -u lumenos -f
```

### 1.4 Compilare e aggiornare

Dal Mac:

```bash
cd backend
dart compile exe --target-os=linux --target-arch=arm64 bin/lumenos.dart -o build/lumenos
scp build/lumenos vm:/tmp/lumenos
ssh vm 'sudo install -m 755 /tmp/lumenos /opt/lumenos/lumenos && sudo systemctl restart lumenos'
```

| `uname -m` nella VM | Flag |
| --- | --- |
| `aarch64` | `--target-arch=arm64` |
| `x86_64` | `--target-arch=x64` |

Prima di ogni aggiornamento: snapshot della VM (`incus snapshot create lumenos pre-aggiornamento`). Se qualcosa va storto, `incus snapshot restore lumenos pre-aggiornamento`.

### 1.5 Controllare che risponda

```bash
curl http://192.168.99.150:8080/salute     # {"app":"lumenos","versione":1}
systemctl status lumenos
```

Se non risponde: `incus list`, `incus exec lumenos -- systemctl status lumenos`, `journalctl -u lumenos -n 50`.

### Rete misurata (11 dicembre 2026, dal PC di sviluppo)

| Voce | Valore |
| --- | --- |
| Sottorete | `192.168.99.0/24` |
| Gateway | `192.168.99.1`, MAC `52:54:00:ef:f8:d7` → interfaccia virtuale (router in macchina virtuale, resta sempre accesa) |
| PC di sviluppo | `.138` (Wi-Fi), `.143` (ethernet) |
| Tablet | `.191`, MAC `70:8b:cd:05:e3:35` |
| Indirizzi occupati | `.1 .3 .5 .10 .50 .52 .103 .106 .116 .138 .143 .167 .172 .184 .191 .250 .251` |
| Liberi verificati | `.2 .4 .6–.49 .100 .150 .210` |
| Bridge Hue | **non presente** in rete l'11 dicembre: nessun host risponde a `/description.xml` |
| `.3` e `.10` | pannelli web di amministrazione (pagina di login), non sono Hue |
| `.250` e `.251` | hanno la porta 22 aperta (SSH) |

Conseguenze pratiche:

- l'indirizzo `.50` **non è libero**: lo usa un dispositivo con MAC casuale (compare anche su `.167`). Non usarlo.
- la prenotazione DHCP va fatta nel router, legando il MAC `00:16:3e:99:01:50` della VM a `.150`.
- il bridge Hue va acceso e collegato: serve il suo IP reale prima della tappa 5. Il modo per trovarlo è in `FUNZIONI.md`.
- l'app del telefono non deve fidarsi solo dell'IP: usa mDNS e la lista ARP, perché il router può cambiare gli indirizzi.

## 2. Il tablet (schermo)

### Dati misurati (via ADB, 11 dicembre 2026)

| Voce | Valore |
| --- | --- |
| Modello | ASUS P00C (ZenPad 8"), `ro.product.device` = `P00C_2` |
| Android | 7.0, API 24, build `NRD90M.WW_P00C-V5.3.19-20171219` |
| CPU | MediaTek MT8163, ABI `arm64-v8a` |
| Schermo | 1280 × 800 px, densità 160 dpi → 1280 × 800 dp, 59,99 Hz |
| RAM | 2 GB |
| Spazio libero | 8,9 GB su `/data` |
| Wi-Fi | `CrystalNet`, 2,4 GHz canale 1, 65 Mbps, IP del tablet `192.168.99.191` |
| Lingua | `it-IT` |
| Bootloader | `verifiedbootstate green` → nessun root |
| Launcher attuale | `com.asus.launcher` |
| Alimentazione | alimentatore dedicato 5 V / 2 A. Il cavo USB al PC serve solo per installare |

Conseguenze:

- **API 24**: Flutter gira, ma va disattivato Impeller. Nel `AndroidManifest.xml`:
  `<meta-data android:name="io.flutter.embedding.android.EnableImpeller" android:value="false" />`.
  Renderer Skia su OpenGL ES, che è la strada stabile su Android 7.
- **arm64**: si compila solo per `android-arm64`:
  `flutter build apk --release --target-platform android-arm64`.
- **1 dp = 1 px**: le misure di `DESIGN.md` sono esatte, senza conversioni.
- **Luminosità**: si usa la luminosità della finestra (`screenBrightness`), non quella di sistema. Così non serve il permesso `WRITE_SETTINGS`, che su Android 7 si concede solo a mano, e l'attenuazione al 20 % è un semplice valore della finestra.

### Preparazione (una volta, con il cavo collegato al PC)

```bash
adb devices -l                                  # G6NPCV0169543SZ device
adb install -r tablet/build/app/outputs/flutter-apk/app-release.apk
adb shell svc power stayon true                 # schermo acceso finché c'è alimentazione
adb shell settings put system screen_off_timeout 2147483647
adb shell settings put global stay_on_while_plugged_in 7
adb shell settings put global policy_control immersive.full=*
adb shell wm dismiss-keyguard
adb shell input keyevent 82                     # sblocca se c'è il lucchetto
adb shell am start -n com.lumenos.screen/.MainActivity
```

Valori aggiornati dopo i comandi, da verificare: `settings get system screen_off_timeout` deve dare `2147483647`, `settings get global policy_control` deve dare `immersive.full=*`, `settings get global stay_on_while_plugged_in` deve dare `7`.

`svc power stayon true` attiva lo stesso flag; si usa uno dei due, non entrambi.

### Launcher o app?

La scelta è **app con filtro HOME**. È meglio di un launcher perché non sostituisce il sistema: se l'app si blocca, il tablet resta usabile.

`AndroidManifest.xml` dell'activity principale:

```xml
<intent-filter>
  <action android:name="android.intent.action.MAIN" />
  <category android:name="android.intent.category.LAUNCHER" />
  <category android:name="android.intent.category.HOME" />
  <category android:name="android.intent.category.DEFAULT" />
</intent-filter>
```

Su Android 7 `cmd package set-home-activity` non è affidabile. Quindi:

1. si preme il tasto Home del tablet una volta (o `adb shell am start -a android.intent.action.MAIN -c android.intent.category.HOME`);
2. compare il selettore: si sceglie LumenOS e "Sempre".

In più l'app ha un `BroadcastReceiver` per `BOOT_COMPLETED` che la avvia da sola, così anche senza il ruolo di launcher dopo un riavvio torna a schermo.

Il controllo è: `adb shell dumpsys activity activities | grep -i mResumedActivity` deve mostrare `com.lumenos.screen`.

### Aggiornare lo schermo

```bash
flutter build apk --release --target-platform android-arm64
adb install -r build/app/outputs/flutter-apk/app-release.apk
adb shell am force-stop com.lumenos.screen
adb shell am start -n com.lumenos.screen/.MainActivity
```

### ADB su Wi-Fi (facoltativo)

```bash
adb tcpip 5555                    # con il cavo ancora collegato
adb connect 192.168.99.191:5555
```

Nota: Android 7 dimentica `tcpip` a ogni riavvio del tablet. Con il cavo collegato quando serve non è un problema.

### Primo collegamento al cervello

L'app legge una volta `url` e `token` da:

- codice QR mostrato dal telefono (metodo normale, il tablet lo inquadra);
- oppure file `/sdcard/lumenos.json`, caricato con `adb push`:

```bash
echo '{"url":"http://192.168.99.150:8080","token":"..."}' > /tmp/lumenos.json
adb push /tmp/lumenos.json /sdcard/lumenos.json
```

L'app legge il file, lo cancella e salva i valori in memoria locale.

### Se il backend è spento

Home con gli ultimi dati al 40 %, riga "Cervello non raggiungibile" in alto a destra, puntino luci grigio, comandi disattivati. Riconnessione ogni 5 s per 1 minuto, poi ogni 30 s. Nessun popup, nessuna schermata di errore.

## 3. Limiti di prestazioni

### Backend (VM)

| Regola | Perché |
| --- | --- |
| Un timer per modulo, nessun polling sotto i 5 s | richieste inutili a Hue e a Open-Meteo |
| Una sola richiesta meteo in corso | il servizio gratuito non gradisce raffiche |
| Sfocatura solo quando cambia l'immagine (cache per hash) | evita di rifarla a ogni avvio |
| Fotografia dello stato su disco | il tablet riceve dati subito dopo un riavvio |
| WebSocket, niente polling dai client | meno connessioni aperte |
| Log solo a livello info | journald resta leggibile |

La VM ha risorse in abbondanza: non ci sono più i limiti stretti della Pi 3B. Le misure da tenere d'occhio sono: avvio sotto **1 s**, RAM sotto **200 MB**, risposta a `/stato` sotto **200 ms**.

### Tablet ASUS P00C

| Regola | Perché |
| --- | --- |
| L'app non calcola: nessuna sfocatura, nessun ridimensionamento | MT8163 è lento e scalda |
| Impeller disattivato, Skia su OpenGL ES | Android 7 non è una strada supportata da Impeller |
| Animazioni solo su `opacity` e `transform` | non toccano il layout |
| `RepaintBoundary` su sfondo, pagine e pannelli | meno aree ridisegnate |
| Al massimo un aggiornamento ogni 500 ms, anche se il backend ne manda di più | evita rebuild a raffica |
| Nessuna animazione in loop | GPU e batteria |
| Schermo al 20 % dopo 120 s, dissolvenza 600 ms | niente luce di notte, niente bruciature |
| Una sola immagine di sfondo in memoria | 2 GB di RAM condivisi con il sistema |

Misure da fare prima di chiudere una tappa:

- tocco sul tablet → conferma visiva: sotto **500 ms**;
- tablet: scorrimento fra tre pagine senza frame oltre 40 ms;
- tablet: nessun riscaldamento sensibile dopo un'ora;
- tablet: dopo 10 riavvii torna da solo sulla Home.
