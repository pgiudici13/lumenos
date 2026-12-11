# Piattaforma

Tre macchine, tre programmi, tre cartelle. Nessuno ha una finestra: due app Android e un servizio senza interfaccia.

| Cartella | Programma | Macchina |
| --- | --- | --- |
| `pi/` | servizio Dart, nessuna UI | Raspberry Pi 3B, nascosta |
| `tablet/` | app Flutter Android, solo interfaccia | tablet ASUS P00C |
| `telefono/` | app Flutter Android, comandi | telefono |

```
tablet  ──┐
          ├── Wi-Fi 192.168.99.0/24 ──►  Pi :8080  ──►  bridge Hue, Open-Meteo
telefono ─┘
```

## 1. La Pi (cervello)

Raspberry Pi 3B, ARMv7, 1 GB di RAM, senza monitor. Raspberry Pi OS Lite 32 bit.

- Servizio **Dart puro** compilato AOT. Niente Flutter, niente GPU, niente DRM.
- Indirizzo previsto: **192.168.99.150**, prenotato nel router. Non è ancora assegnato: la Pi non è ancora in rete. Vedi „Rete misurata“ qui sotto.
- Compilazione: sul Mac, per ARM 32 bit. Vedi 1.1.

### 1.1 Immagine e prima installazione

**Immagine: Raspberry Pi OS Lite 32 bit, base Debian Trixie** (l'ultima pubblicata su `raspberrypi.com/software/operating-systems`).

Perché questa:

- **Lite**: la Pi non ha monitor, non serve il desktop;
- **32 bit (armhf)** e non 64: 1 GB di RAM, il servizio è piccolo, il 64 bit occupa memoria in più per niente;
- Trixie usa NetworkManager, quindi `nmcli` funziona come scritto sotto.

Serve una microSD da 8 GB o più, classe A1. Alimentatore 5 V / 2,5 A con micro-USB: un caricatore debole dà riavvii e corruzione della scheda.

**Scrittura della scheda** con Raspberry Pi Imager sul Mac. Prima di scrivere, aprire l'ingranaggio e mettere:

| Impostazione | Valore |
| --- | --- |
| Hostname | `lumenos` (così funziona `lumenos.local`) |
| Utente | `pi`, con una password scelta da te |
| Wi-Fi | `CrystalNet`, password, paese `IT` |
| Fuso orario | `Europe/Rome` |
| Lingua | `it` |
| SSH | attivo, con la chiave pubblica del Mac |
| Servizi aggiuntivi | nessuno |

Poi si inserisce la scheda, si dà corrente e si aspetta 2–3 minuti.

```bash
ssh pi@lumenos.local
sudo apt update && sudo apt full-upgrade -y
sudo timedatectl set-timezone Europe/Rome
sudo rfkill block bluetooth        # non serve, risparmia corrente
```

Non serve installare altro: `shelf`, `http` e `image` sono Dart puro, e `libstdc++6` è già presente nell'immagine. Nessun pacchetto audio, perché la musica esce dal tablet.

**Dart: non si installa sulla Pi.** Si compila sul Mac e si copia il solo eseguibile:

```bash
cd pi
dart pub get
dart compile exe --target-os=linux --target-arch=arm bin/lumenos.dart -o build/lumenos-arm
scp build/lumenos-arm pi@192.168.99.150:/opt/lumenos/lumenos
```

Il cross-compile per Linux ARM 32 esiste da Dart 3.9. **Va provato subito**, con un `hello world`: se non funziona, si ripiega sull'installazione di Dart sulla Pi:

```bash
sudo apt install -y apt-transport-https wget
wget -qO- https://dl-ssl.google.com/linux/linux_signing_key.pub | sudo gpg --dearmor -o /usr/share/keyrings/dart.gpg
echo 'deb [signed-by=/usr/share/keyrings/dart.gpg arch=armhf] https://storage.googleapis.com/download.dartlang.org/linux/debian stable main' \
  | sudo tee /etc/apt/sources.list.d/dart_stable.list
sudo apt update && sudo apt install -y dart
```

In quel caso la compilazione avviene sulla Pi (`dart compile exe bin/lumenos.dart -o lumenos`) e richiede 1–2 minuti.

**Musica.** I file si copiano dal Mac via SSH, senza Samba e senza condivisioni:

```bash
ssh pi@192.168.99.150 'sudo mkdir -p /opt/lumenos/musica && sudo chown pi:pi /opt/lumenos/musica'
rsync -av --progress ~/Musica/ pi@192.168.99.150:/opt/lumenos/musica/
```

Se la libreria supera i 20 GB, `/opt/lumenos/musica/` diventa il punto di mount di un disco USB: montaggio in `/etc/fstab` con `nofail`, così la Pi parte anche senza disco.

### Rete misurata (11 dicembre 2026, dal PC di sviluppo)

| Voce | Valore |
| --- | --- |
| Sottorete | `192.168.99.0/24` |
| Gateway | `192.168.99.1`, MAC `52:54:00:ef:f8:d7` → interfaccia virtuale (router in macchina virtuale, resta sempre accesa) |
| PC di sviluppo | `.138` (Wi-Fi), `.143` (ethernet) |
| Tablet | `.191`, MAC `70:8b:cd:05:e3:35` |
| Indirizzi occupati | `.1 .3 .5 .10 .50 .52 .103 .106 .116 .138 .143 .167 .172 .184 .191 .250 .251` |
| Liberi verificati | `.2 .4 .6–.49 .100 .150 .210` |
| Bridge Hue | **non presente** in rete: nessun host risponde a `/description.xml` |
| `.3` e `.10` | pannelli web di amministrazione (pagina di login), non sono Hue |
| `.250` e `.251` | hanno la porta 22 aperta (SSH) |

Conseguenze pratiche:

- l'indirizzo `.50` **non è libero**: lo usa un dispositivo con MAC casuale (compare anche su `.167`). Non usarlo.
- la prenotazione DHCP va fatta nel router virtuale, legando la MAC `b8:27:eb:…` della Pi 3B a `.150`. Se il router non permette prenotazioni, si mette l'indirizzo statico sulla Pi.
- il bridge Hue va acceso e collegato: serve il suo IP reale prima della tappa 5. Il modo per trovarlo è in `FUNZIONI.md`.
- l'app del telefono non deve fidarsi solo dell'IP: usa mDNS e la lista ARP, perché il router virtuale può cambiare gli indirizzi.

### Trovare la Pi alla prima accensione

```bash
arp -an | grep -i 'b8:27:eb'          # MAC del Raspberry Pi 3B
ssh pi@lumenos.local                 # se Avahi risponde
nmap -sn 192.168.99.0/24             # se arp non basta
```

Se compare un host nuovo senza nome, si prova `ssh pi@<ip>` e `curl http://<ip>:8080/salute`. Quando risponde `{"app":"lumenos"}`, è lei: si annota l'IP e si prenota nel router.

Indirizzo statico sulla Pi, se serve (Raspberry Pi OS con NetworkManager):

```bash
nmcli con mod "preconfigurato" ipv4.addresses 192.168.99.150/24 \
  ipv4.gateway 192.168.99.1 ipv4.dns 192.168.99.1 ipv4.method manual
nmcli con up "preconfigurato"
```

```
/opt/lumenos/
├── lumenos                  # eseguibile
├── config/config.json       # scritto solo dal telefono
├── config/segreto.txt       # token dei client
├── config/sfondo.png        # originale
└── cache/sfondo_sfocato.png # 1280 × 800, sfocato una volta sola
```

`/etc/systemd/system/lumenos.service`:

```ini
[Unit]
Description=LumenOS brain
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=pi
WorkingDirectory=/opt/lumenos
ExecStart=/opt/lumenos/lumenos --config /opt/lumenos/config/config.json
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
```

```bash
sudo systemctl daemon-reload && sudo systemctl enable --now lumenos
journalctl -u lumenos -f
```

Aggiornamento: copiare in `lumenos.nuovo`, `mv`, `chmod +x`, `systemctl restart lumenos`.

Ora: `timedatectl set-timezone Europe/Rome` una volta; il servizio forza comunque il suo fuso. Senza rete all'avvio il servizio parte e serve la cache.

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
| Alimentazione | cavo USB al PC durante le misure, `AC powered: false`, batteria al 51 %. In uso: alimentatore dedicato 5 V / 2 A |

Conseguenze:

- **API 24**: Flutter gira, ma va disattivato Impeller. Nel `AndroidManifest.xml`:
  `<meta-data android:name="io.flutter.embedding.android.EnableImpeller" android:value="false" />`.
  Renderer Skia su OpenGL ES, che è la strada stabile su Android 7.
- **arm64**: si compila solo per `android-arm64`:
  `flutter build apk --release --target-platform android-arm64`.
- **1 dp = 1 px**: le misure di `DESIGN.md` sono esatte, senza conversioni.
- **Alimentazione**: il tablet sta su un **alimentatore 5 V / 2 A**, sempre acceso. Il cavo USB al PC serve solo per installare e aggiornare: in quel momento si stacca l'alimentatore e la batteria regge. L'app parla con la Pi via Wi-Fi.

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

### ADB su Wi-Fi (facoltativo, se il tablet passa a un caricatore)

```bash
adb tcpip 5555                    # con il cavo ancora collegato
adb connect 192.168.99.191:5555
```

Nota: Android 7 dimentica `tcpip` a ogni riavvio del tablet. Con il cavo sempre collegato non serve.

### Primo collegamento al cervello

L'app legge una volta `url` e `token` da:

- codice QR mostrato dal telefono (metodo normale, il tablet lo inquadra);
- oppure file `/sdcard/lumenos.json`, caricato con `adb push`:

```bash
echo '{"url":"http://192.168.99.150:8080","token":"..."}' > /tmp/lumenos.json
adb push /tmp/lumenos.json /sdcard/lumenos.json
```

L'app legge il file, lo cancella e salva i valori in memoria locale.

### Se la Pi è spenta

Home con gli ultimi dati al 40 %, riga "Cervello non raggiungibile" in alto a destra, puntino luci grigio, comandi disattivati. Riconnessione ogni 5 s per 1 minuto, poi ogni 30 s. Nessun popup, nessuna schermata di errore.

## 3. Limiti di prestazioni

### Pi 3B

| Regola | Perché |
| --- | --- |
| Sfocatura **una sola volta** al cambio sfondo | costa secondi di CPU |
| Sfondo sfocato a 1280 × 800, una sola immagine | il tablet scarica un file solo |
| Cache su disco per sfondo, meteo e stato | risposta in meno di un secondo dopo un riavvio |
| Un timer per modulo, nessun polling sotto i 5 s | la CPU è il collo di bottiglia |
| WebSocket, niente polling dai client | meno richieste |
| Solo `dart:io`, `shelf`, `http`, `image` | avvio sotto 2 s, RAM sotto 80 MB |
| `ETag` sullo sfondo | il tablet non riscarica |
| Log solo a livello info | la SD card si consuma |

### Tablet ASUS P00C

| Regola | Perché |
| --- | --- |
| L'app non calcola: nessuna sfocatura, nessun ridimensionamento | MT8163 è lento e scalda |
| Impeller disattivato, Skia su OpenGL ES | Android 7 non è una strada supportata da Impeller |
| Animazioni solo su `opacity` e `transform` | non toccano il layout |
| `RepaintBoundary` su sfondo, pagine e pannelli | meno aree ridisegnate |
| Al massimo un aggiornamento ogni 500 ms, anche se la Pi ne manda di più | evita rebuild a raffica |
| Nessuna animazione in loop | GPU e batteria |
| Schermo al 20 % dopo 120 s, dissolvenza 600 ms | niente luce di notte, niente bruciature |
| Una sola immagine di sfondo in memoria | 2 GB di RAM condivisi con il sistema |

Misure da fare prima di chiudere una tappa:

- servizio Pi: avvio sotto **2 s**, RAM sotto **80 MB**;
- tocco sul tablet → conferma visiva: sotto **500 ms**;
- tablet: scorrimento fra tre pagine senza frame oltre 40 ms;
- tablet: nessun riscaldamento sensibile dopo un'ora;
- tablet: dopo 10 riavvii torna da solo sulla Home.
