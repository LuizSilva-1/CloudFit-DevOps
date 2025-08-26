#!/usr/bin/env bash
set -euo pipefail

echo "[deploy] Iniciando deploy simulado..."
# Exemplo de empacotamento
zip -qr build-artifact.zip api/ || true

echo "[deploy] Validando artefato..."
if [ -f build-artifact.zip ]; then
  echo "[deploy] Artefato pronto (build-artifact.zip)."
else
  echo "[deploy] Falha ao gerar artefato" >&2
  exit 1
fi

echo "[deploy] (SIMULADO) Enviaria o artefato para a instância EC2 via SSH/CodeDeploy."
echo "[deploy] Finalizado."