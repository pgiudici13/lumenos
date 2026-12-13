# Piattaforma

Tre programmi, tre cartelle. Nessuno ha una finestra: due app Android e un servizio senza interfaccia.

| Cartella | Programma | Macchina |
| --- | --- | --- |
| `backend/` | servizio Dart, nessuna UI | macchina virtuale Linux su un mini PC |
| `tablet/` | app Flutter Android, solo interfaccia | tablet ASUS P00C |
| `telefono/` | app Flutter Android, comandi e configurazione | Samsung Galaxy S26 |

```
tablet  ──┐
          ├── Wi-Fi 192.168.99.0/24 ──►  VM :8080  ──►  bridge Hue, Open-Meteo
telefono ─┘
```

La Raspberry Pi 3B non fa più parte del progetto: è stata sostituita dal mini PC con una macchina virtuale.

## 1. Il backend (container su mini PC)

**Aggiornamento del 12 dicembre:** il backend gira in un **container Docker**, non più in una VM da 2 GB, e ha **512 MB di RAM**. Si costruisce con `backend/Dockerfile` e si avvia con `backend/compose.yaml` (`mem_limit: 512m`). Il processo deve stare sotto **150 MB**. Il piano completo è in `PIANO-BACKEND.md`.

| Voce | Valore |
| --- | --- |
| Host | mini PC di famiglia, Linux, sempre acceso |
| Container | Docker (funziona su x86_64 e su aarch64) |
| Architettura | **da verificare** con `uname -m` dentro il container |
| Guest | Debian 13 minimale, senza ambiente grafico |
| Risorse | 2 vCPU, **512 MB** di RAM, 4 GB di sistema, disco dati separato |
| Servizio | Dart compilato AOT, unità systemd, `Restart=always` |
| Indirizzo | **192.168.99.150**, prenotato per il MAC della VM |
| Nome | `lumenos.local` via Avahi |
| Dati | `/srv/lumenos/` (disco dati), eseguibile in `/opt/lumenos/` |

Proxmox non è una scelta possibile su ARM ed è una complicazione inutile su un mini PC già Linux: si usa solo se l'host è x86_64 e lo si vuole dedicare interamente alle VM.

### 1.0 Il pacchetto per il mini PC

Il mini PC non compila niente: riceve un pacchetto già pronto, con due binari
Linux (`arm64` e `x64`), il `Dockerfile` che li mette in un'immagine `debian:slim`,
il `compose.yaml` e lo script di installazione. Servono solo Docker e il plugin
`docker compose`.

Sul Mac (o dove c'è l'SDK Dart):

```bash
cd backend
./crea_pacchetto.sh
# → backend/dist/lumenos-0.1.0-linux.tar.gz (7,4 MB)
```

Sul mini PC:

```bash
tar -xzf lumenos-0.1.0-linux.tar.gz
cd lumenos-0.1.0
./installa.sh
```

`installa.sh` legge `uname -m`, copia il binario giusto (`bin/lumenos-linux-arm64`
o `bin/lumenos-linux-x64`) in `bin/lumenos`, avvia `docker compose up -d --build`
con `mem_limit: 512m` e stampa indirizzo e token. La porta si cambia con
`LUMENOS_PORTA=9000 ./installa.sh`.

Il volume `lumenos-dati` contiene tutto: configurazione, token, stato, sfondo e
musica. Resta anche cambiando pacchetto, quindi un aggiornamento non perde i
dati.

Prova fatta il 12 dicembre sul Mac (ARM) con il pacchetto scompattato in `/tmp`
e porta 8099: container `healthy`, `GET /salute` risponde, token creato da solo,
**4,6 MB** di RAM. Il binario `x64` è compilato ma non provato su un mini PC
Intel.

### 1.1 Creare il container

Sul mini PC, con Docker installato:

```bash
cd backend
sudo docker compose up -d --build
```

Il container ascolta sulla porta 8080, tiene i dati nel volume `lumenos-dati` montato su `/srv/lumenos`, ha `mem_limit: 512m` e `restart: unless-stopped`. `aarch64` e `x86_64` funzionano allo stesso modo: l'immagine si compila sull'host.

Se il volume deve stare su un disco dati separato, prima di avviare:

```bash
docker volume create --driver local --opt type=none --opt o=bind \
  --opt device=/mnt/dati/lumenos lumenos-dati
```

Non serve un MAC fisso per il container: il traffico esce dalla scheda dell'host.

### 1.2 Rete

- **Porta pubblicata** (`8080:8080`): il tablet raggiunge il mini PC all'indirizzo della rete `192.168.99.0/24` e Docker inoltra alla porta del processo.
- **Indirizzo fisso** `.150`: prenotazione DHCP nel router sul MAC della scheda del mini PC, non più su quello della VM. Così l'indirizzo non cambia e tablet e telefono non si riconfigurano.
- **mDNS**: `sudo apt install -y avahi-daemon` sull'host, hostname `lumenos`. Se l'host è in Wi-Fi, la scoperta può non passare: resta l'indirizzo fisso.
- **Avvertenza Wi-Fi**: se il mini PC è collegato in Wi-Fi invece che con il cavo, il bridge può non far passare il traffico delle VM: gli access point scartano i pacchetti con MAC diverso da quello autenticato. In quel caso serve il cavo, oppure NAT con inoltro di porta — e allora la scoperta automatica non funziona più e resta solo l'indirizzo fisso.

### 1.3 Dentro il container

L'immagine (`backend/Dockerfile`) crea l'utente `lumenos` e le cartelle `/srv/lumenos/{config,cache,musica}`. L'orologio del container è quello dell'host: l'host deve stare in UTC, il fuso di Roma sta nel codice.

Comandi utili:

```bash
sudo docker compose logs -f
sudo docker compose restart
sudo docker stats --no-stream lumenos
```

### 1.4 Aggiornare

Con il pacchetto: si scompatta quello nuovo, si entra nella cartella e si lancia
`./installa.sh`. Il volume resta.

Dal sorgente:

```bash
cd backend
sudo docker compose up -d --build
```

Non serve cross-compile: l'immagine compila per l'architettura dell'host. I dati restano nel volume `lumenos-dati`.

### 1.5 Controllare che risponda

```bash
curl http://192.168.99.150:8080/salute     # {"app":"lumenos","versione":1}
sudo docker compose ps
```

Se non risponde: `sudo docker compose logs -n 50`, `curl http://127.0.0.1:8080/salute` sull'host, `sudo docker stats --no-stream lumenos`.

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
- la prenotazione DHCP va fatta nel router, legando il MAC della scheda del mini PC a `.150` (il MAC `00:16:3e:99:01:50` era quello della VM, che non si usa più).
- il bridge Hue va acceso e collegato: serve il suo IP reale prima della tappa 5. Il modo per trovarlo è in `FUNZIONI.md`.
- l'app del telefono non deve fidarsi solo dell'IP: usa mDNS e la lista ARP, perché il router può cambiare gli indirizzi.

## 2. Il tablet (schermo)

### Dati misurati (via ADB, 11 dicembre 2026)

| Voce | Valore |
| --- | --- |
| Modello | ASUS P00C (ZenPad 8\"), `ro.product.device` = `P00C_2` |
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
  `<meta-data android:name=\"io.flutter.embedding.android.EnableImpeller\" android:value=\"false\" />`.
  Renderer Skia su OpenGL ES, che è la strada stabile su Android 7.
- **arm64**: si compila solo per `android-arm64`:
  `flutter build apk --release --target-platform android-arm64`.
- **1 dp = 1 px**: le misure di `DESIGN.md` sono esatte, senza conversioni.
- **Luminosità**: si usa la luminosità della finestra (`screenBrightness`), non quella di sistema. Così non serve il permesso `WRITE_SETTINGS`, che su Android 7 si concede solo a mano.

### Pagine del tablet

Il tablet mostra due tipi di pagina:

- **Home**: pagina separata, non fa parte della griglia. Al centro l'orologio lock-screen; in basso a destra il meteo, senza pannello.
- **Griglia widget**: 12 slot (4 colonne × 3 righe). Ogni slot è **296 × 224 dp**. Un widget può occupare 1, 2×1, 1×2 o 2×2 slot, come configurato dal telefono.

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
  <action android:name=\"android.intent.action.MAIN\" />
  <category android:name=\"android.intent.category.LAUNCHER\" />
  <category android:name=\"android.intent.category.HOME\" />
  <category android:name=\"android.intent.category.DEFAULT\" />
</intent-filter>
```

Su Android 7 `cmd package set-home-activity` non è affidabile. Quindi:

1. si preme il tasto Home del tablet una volta (o `adb shell am start -a android.intent.action.MAIN -c android.intent.category.HOME`);
2. compare il selettore: si sceglie LumenOS e \"Sempre\".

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

### Primo collegamento al backend

L'app legge una volta `url` e `token` da:

- codice QR mostrato dal telefono (metodo normale, il tablet lo inquadra);
- oppure file `/sdcard/lumenos.json`, caricato con `adb push`: l'app chiede il permesso della memoria con il canale `com.lumenos.screen/sistema` (`permessoLettura`, `leggiFile`), legge il file e lo cancella. Su Android 7 il permesso arriva già all'installazione;
- oppure, per le prove, valori compilati dentro l'APK:

```bash
flutter build apk --release --target-platform android-arm64 \
  --dart-define=LUMENOS_URL=http://127.0.0.1:8080 \
  --dart-define=LUMENOS_TOKEN=<token>
adb reverse tcp:8080 tcp:8080   # il tablet vede il backend del Mac su 127.0.0.1
```

Il manifest di release ha `<uses-permission android:name="android.permission.INTERNET"/>`: senza, l'APK di release non apre nessuna connessione.

Con il file:


```bash
echo '{\"url\":\"http://192.168.99.150:8080\",\"token\":\"...\"}' > /tmp/lumenos.json
adb push /tmp/lumenos.json /sdcard/lumenos.json
```

L'app legge il file, lo cancella e salva i valori in memoria locale.

### Schermata di blocco

Il tablet deve riaccendersi sulla Home, senza schermata di blocco. Metodi provati il 12 dicembre sul ASUS P00C (Android 7.0, nessun root):

| Metodo | Esito |
| --- | --- |
| Flag `FLAG_SHOW_WHEN_LOCKED` e `FLAG_DISMISS_KEYGUARD` nella `MainActivity` | **Funziona**: dopo lo spegnimento dello schermo la Home è subito visibile, `mShowingLockscreen=false` |
| Blocco schermo "Nessuno" o "Scorri" nelle impostazioni di Android | Da fare a mano, una volta. Con un PIN il blocco resta |
| `settings put secure lockscreen.disabled 1` (e `lockscreen_disabled`) | Impostato, ma da solo **non basta** su questa ROM |
| `locksettings set-disabled true` | Non c'è su Android 7: comando assente |
| `cmd lock_settings set-disabled true` | Presente come nome, ma "No shell command implementation" |
| `wm dismiss-keyguard` | Toglie il blocco solo in quel momento |
| Device owner + `setKeyguardDisabled` | Solo da Android 9, non serve qui |

Conclusione: i due flag nell'app bastano, perché l'app è il launcher. Il PIN non va mai impostato: con un blocco sicuro nessuno di questi metodi funziona senza root o device owner.

In più restano attivi: `stay_on_while_plugged_in 7`, `screen_off_timeout` al massimo, modalità immersiva e `keepScreenOn`.

### Se il backend è spento

- **Home**: orologio e meteo mostrano gli ultimi dati al 40 %, riga \"Backend non raggiungibile\" in alto a destra, puntino luci grigio, comandi disattivati.
- **Griglia widget**: widgets al 40 %, nessun comando attivo.
- Riconnessione ogni 5 s per 1 minuto, poi ogni 30 s. Nessun popup, nessuna schermata di errore.

## 3. Limiti di prestazioni

### Backend (VM)

| Regola | Perché |
| --- | --- |
| Un timer per modulo, nessun polling sotto i 5 s | richieste inutili a Hue e a Open-Meteo |
| Una sola richiesta meteo in corso | il servizio gratuito non gradisce raffiche |
| Sfocatura solo quando cambia l'immagine (cache per hash) | evita di rifarla a ogni avvio |
| Per lo sfondo animato: decodifica video/sequenza, sfocà frame, salva in cache | evita di rifare sfocatura a ogni frame |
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
| Nessuna animazione in loop sul tablet | GPU e batteria |
| La luminosità non si abbassa da sola | lo schermo deve restare leggibile a distanza |
| Una sola immagine di sfondo in memoria per volta | 2 GB di RAM condivisi con il sistema |
| Lo sfondo animato: frame già sfocati dal backend, isolati in `RepaintBoundary` | il tablet non calcola pixel, solo cross-fade 600 ms |

Misure da fare prima di chiudere una tappa:

- tocco sul tablet → conferma visiva: sotto **500 ms**;
- tablet: scorrimento fra tre pagine senza frame oltre 40 ms;
- tablet: nessun riscaldamento sensibile dopo un'ora;
- tablet: dopo 10 riavvii torna da solo sulla Home.
