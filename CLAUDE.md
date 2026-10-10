# matlab-remote

Esegue script MATLAB su Win11, sulla stessa LAN, da Claude Code su Debian.
Nessun toolbox/Engine MATLAB installato: solo SSH (OpenSSH Server su Win11).

## Come usare

```bash
source/mrun.sh <script.m> [file_output_remoto]
```

- Copia `<script.m>` in `C:/matlab-remote` su Win11 via `scp`.
- Lo esegue con `matlab -batch` via `ssh` (exit code propagato).
- Se `[file_output_remoto]` è dato, lo recupera in `output/`.

Esempio:
```bash
source/mrun.sh input/test_remote.m result.txt
cat output/result.txt   # 5050
```

## Vincoli noti

- **Path Windows: usare sempre `/` non `\`.** `scp` su Win32-OpenSSH raddoppia i
  backslash e rompe il path remoto (bug verificato). MATLAB e `cmd.exe` accettano
  `/` senza problemi.
- **`matlab -batch` non eredita sempre la cwd** impostata da `cd /d` in cmd. Il
  wrapper forza `cd('C:/matlab-remote')` dentro la chiamata `-batch`.
- Lo script `.m` deve chiamarsi come una funzione/script MATLAB valido (il nome
  file, senza `.m`, è il comando lanciato).
- Host: da `matlab-remote.env` (gitignored; vedi `matlab-remote.env.example`): `MATLAB_HOST_LAN` (mDNS) con fallback `MATLAB_HOST_TS` (Tailscale). Override: `MATLAB_HOST=utente@host`. Auth: chiave SSH
  (`~/.ssh/id_ed25519`), niente password configurata sul lato Debian.
- Cartella di lavoro remota: `C:/matlab-remote`.

## Setup Win11

Guida completa: `docs/setup-win11.md`.

## Struttura

- `input/` — script `.m` da eseguire
- `output/` — risultati recuperati da Win11
- `source/mrun.sh` — wrapper di esecuzione remota
- `docs/` — setup e riferimenti
