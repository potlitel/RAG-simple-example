#!/usr/bin/env bash
# =============================================================================
# retomar_descarga_coder.sh  (version ROBUSTA: wget + registro)
# -----------------------------------------------------------------------------
# Reanuda la descarga de qwen2.5-coder:7b vía proxy corporativo usando `wget`
# (que sobrevive a cortes del proxy con -c), y luego registra el modelo con
# `ollama pull` (que solo baja los blobs pequeños y escribe el manifest).
#
# Por qué wget y no ollama pull directo:
#   El descargador propio de Ollama se trunca en este proxy y queda "stuck".
#   wget -c reanuda limpio sobre el nombre FINAL del blob (sin -partial), así
#   `ollama serve` no lo borra al arrancar.
#
# Uso:
#   setsid nohup ./scripts/retomar_descarga_coder.sh > /tmp/opencode/retomar.log 2>&1 < /dev/null &
# =============================================================================

MODELO="qwen2.5-coder:7b"
PROXY="http://proxy.agrimpex.cu:3128"
DIGEST="sha256:60e05f2100071479f596b964f89f510f057ce397ea22f2833a0cfe029bfc2463"
D="$HOME/.ollama/models/blobs/sha256-60e05f2100071479f596b964f89f510f057ce397ea22f2833a0cfe029bfc2463"
URL="https://registry.ollama.ai/v2/library/qwen2.5-coder/blobs/$DIGEST"
INTERVALO_SEG=60

export http_proxy="$PROXY" https_proxy="$PROXY" HTTP_PROXY="$PROXY" HTTPS_PROXY="$PROXY"
export no_proxy="localhost,127.0.0.1,::1"
export PATH="$HOME/.local/opt/ollama/bin:$PATH"

# 1) Descargar el blob pesado con wget (reanudable, infinitos reintentos)
while true; do
    echo "[$(date '+%F %T')] wget -c del blob de $MODELO ..."
    if wget -c -q --tries=0 --timeout=60 --waitretry=10 --no-check-certificate -O "$D" "$URL"; then
        echo "[$(date '+%F %T')] Blob descargado. Verificando SHA..."
        ACT=$(sha256sum "$D" | cut -d' ' -f1)
        EXP="60e05f2100071479f596b964f89f510f057ce397ea22f2833a0cfe029bfc2463"
        if [ "$ACT" = "$EXP" ]; then
            echo "[$(date '+%F %T')] SHA OK. Registrando con ollama pull..."
            # 2) Registrar: ollama pull ve el blob presente y solo baja lo pequeño
            if ollama pull "$MODELO"; then
                echo "[$(date '+%F %T')] ¡MODELO LISTO!"; ollama list; exit 0
            fi
        else
            echo "[$(date '+%F %T')] SHA NO COINCIDE, reintentando descarga..."; rm -f "$D"
        fi
    fi
    echo "[$(date '+%F %T')] Reintentando en ${INTERVALO_SEG}s..."; sleep "$INTERVALO_SEG"
done
