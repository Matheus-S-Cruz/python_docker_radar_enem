# Checklist Unificado de Entrega Final — Respostas (Radar ENEM)

**Unidade Curricular:** Computação em Nuvem (4ª fase CDIA)
**Escopo:** Incrementos 1 a 7 + EaD 4, 5 e 6
**Grupo:** Matheus Silva da Cruz · Nicolas André Krause de Mello · João Paulo Araujo Cappeletti

- **Repositório (laboratórios de nuvem):** https://github.com/Matheus-S-Cruz/python_docker_radar_enem
- **Repositório (aplicação Radar ENEM):** https://github.com/joaopaulo0611/facilita-enem
- **URL pública (front):** https://facilita-enem-eta.vercel.app
- **URL pública (API / health):** https://radar-enem-api.onrender.com/ · docs em `/docs`

> **Legenda de status:** ✅ pronto (evidência no repo) · ⚠️ parcial (precisa de ajuste/print) · ❌ a fazer.
> Este documento mapeia cada um dos 18 itens à evidência real. Onde um item ainda não
> está coberto, está marcado como ❌/⚠️ com honestidade — não há evidência inventada.

---

## Identificação da Equipe (Página 1)

| Integrante | Camada(s) sob responsabilidade | Commits / Evidências |
|-----------|--------------------------------|----------------------|
| Matheus Silva da Cruz | Admin/Ops — deploy, segredos, provedor de nuvem | Branches `aula-*`, estrutura dos laboratórios |
| Nicolas André Krause de Mello | Dev Backend — repositório, logs, documentação | Relatórios e documentação da Aula 13 |
| João Paulo Araujo Cappeletti | Eng. de Dados — camadas `raw`/`processed`/Gold | ⬜ _registrar commit próprio_ |

> ⚠️ **Rastreabilidade:** cada integrante precisa de ao menos 1 commit próprio. Confirmar que
> o João Paulo tem um commit atribuído à conta dele antes do envio.

---

## Bloco 1 — Segurança, Redes e Observabilidade (EaD 4 e 5)

### Item 1 — Segregação de rede e portas mínimas ✅
Diagrama e evidência do isolamento de rede. Banco e cache em rede interna
(`internal: true`), sem porta publicada no host; só a app expõe a porta.
- **Evidências:** `aula_11_redes/` (diagrama VPC: `radar-enem-network/evidencias/04_diagrama_vpc.png`, `diagrama_vpc.svg`) · `aula_12_seguranca_rede/` (cenário seguro × inseguro) · `aula_13_.../war-room/evidencias/print3_4.png` (portas/isolamento).
- **Resultado:** 5432 e 6379 → BLOQUEADO (OK); nenhuma porta de banco/cache/SSH em `0.0.0.0/0`.

### Item 2 — Isolamento de dados e banco ✅
Comprovação por `docker-compose.yml`: `db` e `cache` **sem** `ports:` publicadas, na
rede `radar-back` com `internal: true` (sem gateway para fora).
- **Evidências:** `aula_13_.../war-room/docker-compose.yml` · `aula_12_seguranca_rede/auditoria-rede/docker-compose.seguro.yml` · `print3_4.png` (teste negativo + `Internal=true`).
- **Na produção real:** o Radar ENEM não usa banco exposto — a API lê a Gold (Parquet) do próprio serviço no Render, sem porta de dados pública.

### Item 3 — Zero credenciais no repositório ✅ (atende à Regra Eliminatória)
Auditoria com **gitleaks** no histórico: `leaks found: 0`. Segredos externalizados por
variável de ambiente (`.env`), com `.env` no `.gitignore` e `.env.example` só com nomes.
- **Evidências:** `aula_13_.../war-room/evidencias/print1.png` (gitleaks limpo) e `print2.png` (pre-commit bloqueia commit com segredo) · `.gitignore` (regra `*.env`) · `.env.example`.

### Item 4 — IAM e matriz de permissões ✅
Matriz de acessos por menor privilégio (4 papéis) + regra de **Deny explícito** +
auditoria anti-BOLA. Plano de correção: histórico limpo, nada a corrigir.
- **Evidências:** `aula_13_.../RELATORIO.md` (Matriz IAM + anti-BOLA) · `war-room/iam/policy_deny_explicito.json` · `print5.png`.

### Item 5 — Logs, métricas e registro de falha ✅
Logs reais de sucesso (200) e erro (500), `docker stats` em repouso × carga, e
incidente simulado (Chaos Engineering) com causa raiz e MTTR.
- **Evidências:** `print6.png` (docker stats + 2xx/4xx/5xx + p95), `print7.png` (logs 200/404/500), `print8a/8b.png` (chaos: `ExitCode=137`, MTTR 2 s) · `aula_06_teste_estresse/` (carga com Locust) · `aula_07_producao/` (incidente e recuperação).

### Item 6 — Alerta operacional proposto ✅
1 alerta completo: métrica (disponibilidade `/health` + taxa de 5xx), limiar
(`/health` falhando > 1 min **ou** 5xx > 5% em 5 min), impacto e ação de resposta.
- **Evidências:** `aula_13_.../RELATORIO.md` (seção Alerta Operacional) · `print9a.png`.

### Item 7 — Planilha de custos e controle de ociosidade ✅
Tabela FinOps (Render Free + Vercel), diagnóstico de dimensionamento, ≥ 2 riscos de
cobrança invisível e gatilho de orçamento (70% do teto).
- **Evidências:** `aula_13_.../RELATORIO.md` (seção FinOps) · `print9b.png`.

---

## Bloco 2 — Disponibilidade, Desempenho e Otimização (EaD 6)

### Item 8 — Mapeamento de pontos únicos de falha (SPOF) ⚠️
A arquitetura atual tem SPOFs claros: **instância única** da API no Render Free (sem
redundância) e **cold start** por hibernação. Mitigações possíveis (custo × benefício):
manter 1 instância no Free (custo zero, aceitável para o escopo) e, se necessário,
subir de tier para múltiplas instâncias / health-check ativo.
- **A fazer:** marcar os SPOFs no diagrama final e anexar a proposta justificada.

### Item 9 — Consulta representativa definida ✅
Rota crítica: **`GET /api/radar`** — cálculo de percentil e Z-Score das 5 áreas + média,
com histograma, a partir da Gold em memória. (Alternativa: `/api/modulos/*` com recorte
socioeconômico.)

### Item 10 — Medição de linha de base (Antes) ⚠️
Medição real da rota `/api/radar` na API em produção (Render), 3 execuções:
302,55 ms · 275,38 ms · 389,27 ms (**média ~322 ms**, TTFB ~317 ms).
- **Evidência:** `entrega/10_12_DESEMPENHO.md` + prints da aba Network→Timing do DevTools.

### Item 11 — Melhoria técnica aplicada ✅ (já existe no projeto)
A aplicação **carrega a Gold em memória uma única vez** (`@lru_cache` em `obter_gold`) e
usa **formato colunar Parquet** na camada Gold — pré-cálculo das estatísticas no ETL
(medalhão Bronze→Silver→Gold) em vez de reprocessar microdados a cada requisição.
- **Evidências:** `facilita-backend/dependencias.py` (lru_cache), camada `data/gold/` em Parquet · `entrega/10_12_DESEMPENHO.md`.

### Item 12 — Comparativo de resultados (Antes × Depois) ✅
Tabela antes (1ª carga, sem cache → cold start em segundos) × depois (quente, com cache
→ ~322 ms) com análise desempenho × custo e revisão arquitetural.
- **Evidência:** `entrega/10_12_DESEMPENHO.md`.

---

## Bloco 3 — Base Arquitetural, Persistência e Produção (Inc. 1, 2, 3 e 7)

### Item 13 — URL pública funcional e processo de deploy ✅
Aplicação no ar: front em **https://facilita-enem-eta.vercel.app**, API em
**https://radar-enem-api.onrender.com** (health em `/`, docs em `/docs`). Deploy
documentado (Render + Vercel, variáveis de ambiente, rewrite de `/api`).
- **Evidências:** `facilita-enem/DEPLOY.md` · `render.yaml` · `facilita-frontend/vercel.json`.
- **A fazer:** anexar **captura de tela do navegador** com o site funcionando ponta a ponta.

### Item 14 — Arquitetura final e justificativa de serviços ⚠️
Modelo escolhido: **PaaS** (Render para a API, Vercel para o front) — justificativa:
custo zero, deploy por Git, sem gerência de VM. Alternativas descartadas: VM pura (mais
operação), serverless (cold start + limite de payload para a Gold).
- **Evidências:** `DEPLOY.md` (arquitetura em texto) · `aula_07_producao/docs/arquitetura.md`.
- **A fazer:** **1 diagrama final único** (entrada/proxy → backend → armazenamento → segurança/monitoramento).

### Item 15 — Armazenamento, camadas, volumetria e retenção ⚠️
Arquitetura medalhão: `raw` (microdados INEP) → `bronze`/`silver` (não versionados) →
**`gold`** (Parquet ~16 MB, versionada, lida pela API) → `app`. Volumetria em
`etl/volumetria.json`.
- **Evidências:** `facilita-enem/README.md` e `etl/` · `aula_08_armazenamento/RELATORIO.md` (volumes Docker).
- **A fazer:** consolidar num diagrama das camadas + política de retenção e custo de persistência.

### Item 16 — Documentação operacional (RUNBOOK.md) ✅
RUNBOOK com descrição, pré-requisitos, variáveis (sem senhas), inicialização, health
check, logs, monitoramento, portas e atualização/rollback.
- **Evidências:** `aula_07_producao/RUNBOOK.md`.
- **A fazer (recomendado):** copiar/adaptar o RUNBOOK para o repositório da aplicação (`facilita-enem`) com os comandos reais do Render.

### Item 17 — Plano de backup e recuperação ⚠️
Recuperação de contêiner documentada (investigar → recuperar → validar `/health`) no
RUNBOOK e comprovada no Chaos (MTTR 2 s). Backup de dados: a **Gold é versionada no Git**
(é a cópia preservada; recriável pelo ETL a partir dos microdados do INEP).
- **Evidências:** `aula_07_producao/RUNBOOK.md` (seções 8 e 10) · `print8a/8b.png` (recuperação).
- **A fazer:** escrever no RUNBOOK a seção "o que fazer quando cair" para o ambiente **de produção** (Render), não só para o contêiner local.

### Item 18 — Limpeza de recursos ociosos ⚠️
Os laboratórios usam `scripts/99_limpar.sh` para derrubar stacks e volumes após cada
aula (sem recursos ociosos deixados).
- **Evidências:** `99_limpar.sh` em cada aula.
- **A fazer:** anexar print do painel do Render/Vercel mostrando só os serviços em uso (sem instâncias de teste soltas).

---

## Resumo do status

| Bloco | Itens | Prontos ✅ | Parciais ⚠️ | A fazer ❌ |
|-------|-------|-----------|-------------|-----------|
| 1 — Segurança/Redes/Observabilidade | 1–7 | 1,2,3,4,5,6,7 | — | — |
| 2 — Desempenho | 8–12 | 8, 9, 10, 11, 12 | — | — |
| 3 — Arquitetura/Persistência/Produção | 13–18 | 13, 14, 15, 16, 17 | 18 | — |

> Documentação dos itens 8, 14, 15, 17 na pasta `entrega/`; itens 10 e 12 em
> `entrega/10_12_DESEMPENHO.md`.

**Quase tudo coberto.** Resta apenas o que depende de ação manual, não de documentação:
- **Item 18** — print do painel Render/Vercel mostrando que não há recursos ociosos.
- **Prints** do item 13 (site no navegador — já capturados nas medições de desempenho) para anexar ao PDF.
- **Commit próprio do João Paulo** (rastreabilidade individual).
- Preencher a **Data** e a **Tabela de Contribuição** no documento de entrega.
