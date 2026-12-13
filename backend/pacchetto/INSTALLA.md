# LumenOS sul mini PC

Il pacchetto contiene il backend già compilato per Linux, il `Dockerfile` per
eseguirlo e lo script di installazione. Sul mini PC serve solo Docker.

## Cosa c'è dentro

| File | A cosa serve |
| --- | --- |
| `bin/lumenos-linux-arm64` | backend per mini PC ARM (Raspberry, molti mini PC nuovi) |
| `bin/lumenos-linux-x64` | backend per mini PC Intel/AMD |
| `Dockerfile` | immagine con solo il binario e `curl` per il controllo di salute |
| `compose.yaml` | container `lumenos`, porta 8080, volume `lumenos-dati`, limite 512 MB |
| `installa.sh` | sceglie il binario giusto e avvia il container |
| `config/config.json` | configurazione finale, già dentro l'immagine (meteo Pavia, musica attiva) |
| `config/config.esempio.json` | esempio di configurazione, da copiare se serve |

## Installazione (5 minuti)

1. Copia il pacchetto sul mini PC:

   ```bash
   scp lumenos-<versione>-linux.tar.gz utente@mini-pc:/home/utente/
   ```

   Oppure mettilo su una chiavetta USB.

2. Scompattalo e installa:

   ```bash
   tar -xzf lumenos-<versione>-linux.tar.gz
   cd lumenos-<versione>
   ./installa.sh
   ```

   Lo script controlla Docker e `docker compose`, copia il binario giusto per
   il processore e avvia il container. Alla fine stampa indirizzo e token.

3. Il backend risponde su `http://<ip-del-mini-pc>:8080/salute`.

## Token

Il token è nel volume, non nel pacchetto:

```bash
docker compose exec -T lumenos cat /srv/lumenos/config/segreto.txt
```

Serve al tablet per collegarsi. Il tablet non parla mai con il bridge Hue: manda i comandi al backend e il
backend parla con il bridge. Le luci le prende il backend dal bridge e le
passa al tablet, che le mostra come app a tutto schermo.

## Porta diversa

```bash
LUMENOS_PORTA=9000 ./installa.sh
```

## Aggiornamento

1. Copia il pacchetto nuovo sul mini PC e scompattalo.
2. `cd` nella cartella nuova e `./installa.sh`.
3. Il volume `lumenos-dati` resta: configurazione, token, stato, sfondo e
   musica non si perdono.

## Comandi utili

```bash
docker compose ps                  # stato e salute
docker compose logs -f --tail 50   # log
docker compose down                # fermare
docker compose up -d               # riaccendere
```

## Copia di sicurezza

```bash
docker run --rm -v lumenos-dati:/dati -v "$PWD":/copia debian:13-slim \
  tar -czf /copia/lumenos-dati.tar.gz -C /dati .
```

## Problemi

- **Porta occupata**: usa `LUMENOS_PORTA=9000 ./installa.sh`.
- **Tablet non si collega**: il tablet deve stare nella stessa rete del mini PC.
  Controlla `http://<ip>:8080/salute` da un browser.
- **Luci non rispondono**: apri l'app Bridge Hue sul tablet e controlla
  indirizzo e nome utente del bridge.
