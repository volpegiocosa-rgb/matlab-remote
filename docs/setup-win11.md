# Setup Win11 — Gate G1 [COMPLETATO]

Decisioni: D1 OpenSSH Server, D2 `<nome-pc>.local` (mDNS, solo LAN; Tailscale = sviluppo futuro),
D3 utente amministratore, cartella di lavoro `C:\matlab-remote\`.

Eseguire tutti i comandi in **PowerShell come amministratore**, un comando alla volta.

## 1. Installare OpenSSH Server

**Deviazione eseguita:** `Add-WindowsCapability` lento/bloccato su questa macchina.
Installato invece **Win32-OpenSSH** standalone (stesso risultato, servizio `sshd`):

```powershell
Invoke-WebRequest -Uri https://github.com/PowerShell/Win32-OpenSSH/releases/latest/download/OpenSSH-Win64.zip -OutFile $env:USERPROFILE\Downloads\OpenSSH-Win64.zip
Expand-Archive $env:USERPROFILE\Downloads\OpenSSH-Win64.zip -DestinationPath 'C:\Program Files\OpenSSH-Win64'
cd 'C:\Program Files\OpenSSH-Win64\OpenSSH-Win64'
powershell.exe -ExecutionPolicy Bypass -File install-sshd.ps1
```

Percorso reale installato: `C:\Program Files\OpenSSH-Win64\OpenSSH-Win64\` (lo zip contiene una
sottocartella con lo stesso nome).

Metodo originale (non usato, tenuto come riferimento):
```powershell
Get-WindowsCapability -Online -Name OpenSSH.Server*
Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
```

## 2. Avviare il servizio e renderlo automatico

```powershell
Set-Service -Name sshd -StartupType Automatic
Start-Service sshd
Get-Service sshd        # atteso: Running
```

## 3. Firewall: porta 22 solo dalla LAN

```powershell
Get-NetConnectionProfile          # NetworkCategory deve essere Private
# se Public: Set-NetConnectionProfile -InterfaceAlias "<nome>" -NetworkCategory Private

Get-NetFirewallRule -Name OpenSSH-Server-In-TCP -ErrorAction SilentlyContinue |
  Set-NetFirewallRule -RemoteAddress LocalSubnet
# se la regola non esiste:
New-NetFirewallRule -Name sshd-lan -DisplayName "OpenSSH (LAN)" -Direction Inbound `
  -Protocol TCP -LocalPort 22 -Action Allow -RemoteAddress LocalSubnet
```

Nota futura (Tailscale): aggiungere `100.64.0.0/10` a `-RemoteAddress`.

## 4. Autorizzare la chiave di Debian (utente amministratore)

```powershell
$key = '<contenuto di ~/.ssh/id_ed25519.pub>'
Add-Content -Path C:\ProgramData\ssh\administrators_authorized_keys -Value $key -Encoding ascii
icacls C:\ProgramData\ssh\administrators_authorized_keys /inheritance:r /grant "Administrators:F" /grant "SYSTEM:F"
```

I permessi sono obbligatori: con permessi diversi sshd ignora il file.

## 5. Cartella di lavoro

```powershell
New-Item -ItemType Directory -Force C:\matlab-remote
```

## 6. Verificare MATLAB da riga di comando

```powershell
where.exe matlab                  # deve restituire ...\bin\matlab.exe
matlab -batch "disp(sum(1:100))"  # atteso: 5050
```

Se `where.exe` non trova nulla: aggiungere `C:\Program Files\MATLAB\<release>\bin` al PATH
di **sistema** (Impostazioni > Sistema > Informazioni > Impostazioni di sistema avanzate >
Variabili d'ambiente), poi `Restart-Service sshd`.

## 7. Dati confermati (G1)

- `Get-Service sshd` → `Running`
- `where.exe matlab` → `C:\Program Files\MATLAB\R2025b\bin\matlab.exe`
- `matlab -batch "disp(sum(1:100))"` → `5050`
- Utente Windows: da confermare con `whoami` prima del G2 (serve per `ssh <utente>@<nome-pc>.local`).

## 8. Dopo la verifica G2 (non prima)

Solo dopo che l'accesso a chiave da Debian funziona, disabilitare le password.
Modificare `C:\ProgramData\ssh\sshd_config`:

```
PasswordAuthentication no
```

Poi eseguire `Restart-Service sshd`.
