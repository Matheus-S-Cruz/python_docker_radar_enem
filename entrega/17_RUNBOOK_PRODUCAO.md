# Item 16 e 17 — RUNBOOK de Produção + Backup e Recuperação

**Projeto:** Radar ENEM — Computação em Nuvem (4ª fase CDIA)

Runbook do ambiente **em produção** (Render + Vercel). Complementa o
`aula_07_producao/RUNBOOK.md`, que cobre o contêiner local.

## 1. Descrição do serviço

- **Front-end:** React + Vite, hospedado no **Vercel** — https://facilita-enem-eta.vercel.app
- **Back-end:** API FastAPI (Uvicorn), hospedado no **Render** — https://radar-enem-api.onrender.com
- A API lê a **Gold** (Parquet, ~16 MB) em memória e calcula percentil/Z-Score.

## 2. Pré-requisitos (para operar/implantar)

- Contas no Render e no Vercel (login via GitHub).
- Acesso ao repositório `joaopaulo0611/facilita-enem`.
- Git. (Docker **não** é necessário em produção — o Render builda a partir do `render.yaml`.)

## 3. Variáveis de ambiente (sem senhas)

Definidas no `render.yaml` (nenhuma é segredo):

| Variável | Função |
|----------|--------|
| `PYTHON_VERSION` | Fixa o Python (3.12.3), igual aos testes |
| `ARROW_DEFAULT_MEMORY_POOL=system` | Reduz o pico de RAM ao carregar a Gold |
| `MALLOC_ARENA_MAX=2` | Reduz fragmentação de memória |

> O Render injeta `$PORT` automaticamente; o front usa caminho relativo `/api` (rewrite no `vercel.json`). Não há segredo versionado.

## 4. Inicialização / Deploy

- **Automático:** `git push` na `main` → Render rebuilda a API (se mudou `facilita-backend/`, `data/gold/` ou `data/inscricoes/`) e Vercel rebuilda o front.
- **Comandos que o Render executa** (do `render.yaml`):
  ```bash
  # build
  pip install -r facilita-backend/requirements.txt
  # start
  cd facilita-backend && uvicorn main:app --host 0.0.0.0 --port $PORT
  ```

## 5. Health check

```bash
curl -i https://radar-enem-api.onrender.com/
# esperado: HTTP 200 com corpo JSON do Radar ENEM
```
No Render, `healthCheckPath: /` monitora o serviço. Para validação ponta a ponta,
abrir https://facilita-enem-eta.vercel.app e conferir o carregamento dos dados.

## 6. Consulta de logs

- **Render:** painel do serviço → aba **Logs** (requisições, erros e reinícios).
- **Vercel:** painel do projeto → **Deployments** → logs de build e de função.

## 7. Monitoramento

- **Render:** aba **Metrics** → CPU, memória (atenção: Gold ~400 MB vs. 512 MB do Free) e tempo de resposta.
- Alerta operacional proposto (Item 6): health check de produção (rota `/`) != 200 por > 1 min **ou** taxa de 5xx > 5% em 5 min.

## 8. Portas expostas

- Produção: apenas **HTTPS (443)** público, via Render/Vercel (TLS gerenciado).
- Nenhuma porta de banco/cache/SSH exposta (não há banco; a Gold é lida do disco do serviço).

## 9. Atualização / Rollback

- **Atualizar:** push na `main` (deploy automático).
- **Rollback:** no painel do **Render** → aba **Deploys** → **Rollback** para o deploy anterior (ou `git revert` + push). No **Vercel** → **Deployments** → **Promote** um deploy anterior.

---

## 10. Plano de Backup e Recuperação — "o que fazer quando cair?"

### Backup dos dados
- A **Gold** (o dado que a API lê) é **versionada no Git** (`data/gold/`). Cada commit é uma cópia histórica recuperável.
- As camadas `raw`/`bronze`/`silver` **não** são backup — são descartáveis e recriáveis pelo ETL (`etl/run_pipeline.py`) a partir dos microdados do INEP.
- **Restaurar a Gold:** `git checkout <commit> -- data/gold/` e novo deploy; ou regerar com o pipeline.

### Recuperação da aplicação (passo a passo)

1. **Detectar:** `curl -i https://radar-enem-api.onrender.com/` não responde 200, ou o site não carrega dados.
2. **Diagnosticar (antes de agir):**
   - Render → **Logs**: erro de boot? estouro de memória (OOM)? exceção no startup?
   - Render → **Metrics**: memória no teto (512 MB)?
   - Se foi só hibernação (Free), o 1º acesso reacorda a instância em alguns segundos.
3. **Recuperar conforme a causa:**
   - **Cold start:** aguardar o reacorde; considerar health check externo (ver SPOF #2).
   - **OOM / crash no boot:** conferir `ARROW_DEFAULT_MEMORY_POOL`/`MALLOC_ARENA_MAX`; reiniciar o serviço (**Manual Deploy → Restart**).
   - **Deploy quebrado:** **Rollback** para o último deploy saudável.
   - **Gold corrompida/removida:** restaurar via `git checkout` + redeploy.
4. **Validar:** `curl -i https://radar-enem-api.onrender.com/` retorna 200 e o site carrega os dados ponta a ponta.
5. **Registrar:** anotar causa raiz e tempo até recuperar (MTTR).

> Referência do fluxo validado em laboratório: o Chaos Engineering da Aula 13
> (parada do serviço → diagnóstico por `inspect`/logs → `start` → `/health=200`) teve
> **MTTR de 2 segundos** no contêiner local (`war-room/evidencias/print8a.png` e `print8b.png`).
