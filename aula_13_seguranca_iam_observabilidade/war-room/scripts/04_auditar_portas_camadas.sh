#!/usr/bin/env bash
# PASSO 4 - Teste de Intrusao de Portas e Camadas Docker (Desafio 1.2 / Itens 1 e 2).
# EVIDENCIA EaD 4: print de portas/redes + camadas da imagem + teste negativo BLOQUEADO.
set -uo pipefail   # sem -e: o teste negativo depende de uma conexao que DEVE falhar

IMAGEM="${1:-radar-enem:v4}"

echo "===== (1) Portas publicadas e redes Docker ====="
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
echo
docker network ls
echo

echo "===== (2) Caca a segredos nas camadas da imagem ($IMAGEM) ====="
if docker image inspect "$IMAGEM" >/dev/null 2>&1; then
  if docker history --no-trunc "$IMAGEM" | grep -iE "pass|secret|key|token|AKIA|env=" ; then
    echo ">>> ATENCAO: possivel segredo encontrado nas camadas! Refatore o Dockerfile."
  else
    echo ">>> OK: nenhuma credencial encontrada nas camadas da imagem."
  fi
else
  echo ">>> Imagem $IMAGEM nao encontrada. Rode 'docker compose up -d --build' antes."
fi
echo

echo "===== (3) Teste negativo: acesso externo ao banco 5432 (esperado: BLOQUEADO) ====="
python3 -c "import socket; s=socket.socket(); s.settimeout(2); print('ABERTO (FALHA!)' if s.connect_ex(('127.0.0.1', 5432))==0 else 'BLOQUEADO (OK)')"
echo "----- idem para o cache 6379 -----"
python3 -c "import socket; s=socket.socket(); s.settimeout(2); print('ABERTO (FALHA!)' if s.connect_ex(('127.0.0.1', 6379))==0 else 'BLOQUEADO (OK)')"
echo

echo "===== (3b) Confirmacao de rede interna (Internal: true na radar-back) ====="
docker network inspect radar-war-room_radar-back --format '  radar-back -> Internal={{.Internal}}' 2>/dev/null \
  || echo "  (suba a stack com docker compose up -d para inspecionar a rede)"
echo
echo ">>> Se o banco/cache aparecerem ABERTO (FALHA!), remova 'ports: 5432/6379' do compose."
