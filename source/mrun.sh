#!/usr/bin/env bash
# mrun.sh — esegue uno script MATLAB su Win11 e ne recupera l'output.
#
# Uso:
#   source/mrun.sh <script_locale.m> [file_output_remoto]
#
# - <script_locale.m>: file .m in input/ (o percorso assoluto) da eseguire su Win11.
# - [file_output_remoto]: nome file che lo script scrive in C:\matlab-remote\ (opzionale).
#   Se dato, viene copiato in output/ dopo l'esecuzione.
#
# Requisiti: chiave SSH già autorizzata su Win11 (vedi docs/setup-win11.md).

set -euo pipefail

# Host da matlab-remote.env (gitignored, vedi matlab-remote.env.example).
# LAN per primo, Tailscale come fallback. Override: MATLAB_HOST=utente@host
ENV_FILE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." &>/dev/null && pwd)/matlab-remote.env"
[[ -f "$ENV_FILE" ]] && source "$ENV_FILE"
HOST="${MATLAB_HOST:-${MATLAB_HOST_LAN:?manca matlab-remote.env (vedi .example)}}"
if [[ -z "${MATLAB_HOST:-}" ]] && ! ssh -o BatchMode=yes -o ConnectTimeout=3 "$HOST" true 2>/dev/null; then
  echo "==> LAN non raggiungibile, uso Tailscale" >&2
  HOST="${MATLAB_HOST_TS:?manca MATLAB_HOST_TS in matlab-remote.env}"
fi
# Path Windows con slash in avanti: scp su Win32-OpenSSH raddoppia i backslash
# e rompe il path remoto (bug verificato). MATLAB e cmd.exe accettano '/' comunque.
REMOTE_DIR='C:/matlab-remote'
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." &>/dev/null && pwd)"

usage() { echo "Uso: $0 <script.m> [file_output_remoto]" >&2; exit 1; }

[[ $# -ge 1 ]] || usage
LOCAL_SCRIPT="$1"
REMOTE_OUTPUT="${2:-}"

[[ -f "$LOCAL_SCRIPT" ]] || { echo "Errore: file non trovato: $LOCAL_SCRIPT" >&2; exit 1; }

SCRIPT_NAME="$(basename -- "$LOCAL_SCRIPT")"
FUNC_NAME="${SCRIPT_NAME%.m}"

# Keep-awake: sospensione (AC e batteria) a 0 durante il run, ripristinata in uscita.
# Valori da powercfg (hex, secondi): ultime due righe 0x = AC, DC (indipendente dalla lingua).
HEXES="$(ssh "$HOST" "powercfg /q SCHEME_CURRENT SUB_SLEEP STANDBYIDLE" | grep -o '0x[0-9a-fA-F]\+' | tail -n2 || true)"
AC_SECS="$(sed -n 1p <<<"$HEXES")"; DC_SECS="$(sed -n 2p <<<"$HEXES")"
if [[ -n "$AC_SECS" && -n "$DC_SECS" ]]; then
  trap 'ssh "$HOST" "powercfg /change standby-timeout-ac $((AC_SECS / 60)) & powercfg /change standby-timeout-dc $((DC_SECS / 60))" >/dev/null 2>&1 || true' EXIT
  ssh "$HOST" "powercfg /change standby-timeout-ac 0 & powercfg /change standby-timeout-dc 0"
fi

echo "==> Copio $SCRIPT_NAME su Win11:$REMOTE_DIR" >&2
scp -q "$LOCAL_SCRIPT" "${HOST}:${REMOTE_DIR}/${SCRIPT_NAME}"

echo "==> Eseguo su Win11" >&2
# cd() esplicito dentro -batch: MATLAB può ignorare la cwd ereditata da cmd
# se la preferenza "cartella di lavoro iniziale" è impostata diversamente.
STATUS=0
ssh "$HOST" "matlab -batch \"cd('${REMOTE_DIR}'); ${FUNC_NAME}\"" || STATUS=$?

if [[ -n "$REMOTE_OUTPUT" ]]; then
  mkdir -p "${SCRIPT_DIR}/output"
  echo "==> Recupero $REMOTE_OUTPUT in output/" >&2
  scp -q "${HOST}:${REMOTE_DIR}/${REMOTE_OUTPUT}" "${SCRIPT_DIR}/output/${REMOTE_OUTPUT}"
fi

exit "$STATUS"
