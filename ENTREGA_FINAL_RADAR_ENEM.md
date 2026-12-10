# Entrega Final — Checklist Unificado (Radar ENEM)

**Unidade Curricular:** Computação em Nuvem (4ª fase CDIA)
**Avaliações:** Av 2 (Trabalho Prático Incremental) + Av 3 (Portfólio EaD)
**Escopo:** Incrementos 1 a 7 + EaD 4, 5 e 6

## Identificação da Equipe

- **Grupo:** Matheus Silva da Cruz · Nicolas André Krause de Mello · João Paulo Araujo Cappeletti
- **Repositório (aplicação):** https://github.com/joaopaulo0611/facilita-enem
- **Repositório (laboratórios de nuvem):** https://github.com/Matheus-S-Cruz/python_docker_radar_enem
- **URL pública — Frontend:** https://facilita-enem-eta.vercel.app
- **URL pública — API / health:** https://radar-enem-api.onrender.com/ · docs em `/docs`

| Integrante | Camada(s) sob responsabilidade | Commits / Evidências |
|-----------|--------------------------------|----------------------|
| Matheus Silva da Cruz | Admin/Ops — provedor de nuvem, deploy, segredos; estrutura dos laboratórios | PR #9 (`532e72a`) e demais branches `aula-*` |
| Nicolas André Krause de Mello | Dev Backend — execução, documentação, observabilidade, evidências | PRs #10–#18, #25–#28 |
| João Paulo Araujo Cappeletti | Eng. de Dados — camadas de dados / script de carga | PR #21 (`9891674`) |

> **Regra Eliminatória de Segurança — atendida:** auditoria com gitleaks no histórico
> retornou `leaks found: 0`; segredos externalizados por variável de ambiente e `.env`
> no `.gitignore` (ver Item 3).

---

## Bloco 1 — Segurança, Redes e Observabilidade (Itens 1–7)

### Item 1 — Segregação de rede e portas mínimas
Banco e cache em rede interna (`internal: true`), sem porta publicada no host; só a app
expõe porta. Nenhuma porta de banco/cache/SSH em `0.0.0.0/0`.

![Portas e isolamento de rede](aula_13_seguranca_iam_observabilidade/war-room/evidencias/print3_4.png)

### Item 2 — Isolamento de dados e banco
`docker-compose.yml`: `db` e `cache` sem `ports:`, na rede `radar-back` com
`internal: true`. Teste negativo: 5432 e 6379 → BLOQUEADO (OK). Na produção real, a API
lê a Gold (Parquet) do próprio serviço — sem banco exposto.

### Item 3 — Zero credenciais no repositório
Auditoria gitleaks no histórico: **`leaks found: 0`**. Pre-commit bloqueia commit com
segredo (prova de fogo).

![gitleaks — histórico limpo](aula_13_seguranca_iam_observabilidade/war-room/evidencias/print1.png)

![Prova de Fogo — commit bloqueado](aula_13_seguranca_iam_observabilidade/war-room/evidencias/print2.png)

### Item 4 — IAM e matriz de permissões
Matriz por menor privilégio (4 papéis) + regra de Deny explícito + auditoria anti-BOLA.
Plano de correção: histórico limpo, nada a corrigir.

![Matriz IAM e Deny explícito](aula_13_seguranca_iam_observabilidade/war-room/evidencias/print5.png)

### Item 5 — Logs, métricas e registro de falha
Logs de sucesso (200) e erro (500), `docker stats` repouso × carga e incidente simulado
(Chaos) com causa raiz e MTTR.

![docker stats e distribuição de carga](aula_13_seguranca_iam_observabilidade/war-room/evidencias/print6.png)

![Logs reais 200/404/500](aula_13_seguranca_iam_observabilidade/war-room/evidencias/print7.png)

![Chaos — diagnóstico (causa raiz)](aula_13_seguranca_iam_observabilidade/war-room/evidencias/print8a.png)

![Chaos — recuperação e MTTR](aula_13_seguranca_iam_observabilidade/war-room/evidencias/print8b.png)

### Item 6 — Alerta operacional proposto
Métrica: disponibilidade `/health` + taxa de 5xx. Limiar: `/health` falhando > 1 min
**ou** 5xx > 5% em 5 min. Impacto e ação de resposta definidos.

![Alerta operacional](aula_13_seguranca_iam_observabilidade/war-room/evidencias/print9a.png)

### Item 7 — Planilha de custos e controle de ociosidade
Tabela FinOps (Render Free + Vercel), ≥ 2 riscos de cobrança invisível e gatilho de
orçamento (70% do teto).

![Tabela FinOps](aula_13_seguranca_iam_observabilidade/war-room/evidencias/print9b.png)

> Detalhamento completo do Bloco 1 em `aula_13_seguranca_iam_observabilidade/RELATORIO.md`.

---

## Bloco 2 — Disponibilidade, Desempenho e Otimização (Itens 8–12)

### Item 8 — Mapeamento de pontos únicos de falha (SPOF)
SPOFs: instância única (Render Free), cold start e Gold em RAM. Mitigação de melhor
custo × benefício: **health check externo** (custo zero, elimina o cold start);
redundância de instâncias documentada como próximo passo.
> Detalhe em `entrega/08_SPOF.md`.

### Item 9 — Consulta representativa definida
Rota crítica: **`GET /api/radar`** — percentil e Z-Score das 5 áreas + média, a partir
da Gold em memória.

### Item 10 — Medição de linha de base (API em produção)
Rota `/api/radar`, 3 execuções (serviço aquecido):

| Execução | Total | TTFB |
|----------|-------|------|
| 1 | 302,55 ms | 296,94 ms |
| 2 | 275,38 ms | 269,88 ms |
| 3 | 389,27 ms | 383,82 ms |
| **Média** | **~322 ms** | **~317 ms** |

### Item 11 — Melhoria técnica aplicada
Cache da Gold em memória (`@lru_cache` em `obter_gold`) + Parquet colunar + pré-cálculo
no ETL (medalhão). Carregamento pago **uma vez por processo**, não por requisição.

### Item 12 — Comparativo Antes × Depois
| Cenário | Latência |
|---------|----------|
| Antes (1ª carga / cold start, sem cache) | elevada (segundos) |
| Depois (quente, com cache) | **~322 ms** |

Melhoria **gratuita** (não exige tier pago); trade-off é RAM (~400 MB vs 512 MB do Free).
> Detalhe em `entrega/10_12_DESEMPENHO.md`.

---

## Bloco 3 — Base Arquitetural, Persistência e Produção (Itens 13–18)

### Item 13 — URL pública funcional e processo de deploy
Aplicação no ar em **https://facilita-enem-eta.vercel.app** (front) e
**https://radar-enem-api.onrender.com** (API). Deploy por Git (Render + Vercel),
documentado em `facilita-enem/DEPLOY.md`.

![Radar ENEM funcionando no navegador](website.png)

### Item 14 — Arquitetura final e justificativa de serviços
Modelo **PaaS** (Render para API, Vercel para front). Diagrama, fluxo, alternativas
descartadas (VM, serverless, K8s) e riscos em `entrega/14_ARQUITETURA_FINAL.md`.

### Item 15 — Armazenamento, camadas, volumetria e retenção
Arquitetura medalhão `raw → bronze → silver → gold → app`; Gold em Parquet (~16 MB,
versionada), retenção e custo em `entrega/15_ARMAZENAMENTO_CAMADAS.md`.

### Item 16 — Documentação operacional (RUNBOOK)
RUNBOOK do contêiner (`aula_07_producao/RUNBOOK.md`) e de produção
(`entrega/17_RUNBOOK_PRODUCAO.md`): descrição, variáveis (sem senhas), inicialização,
health check, logs, monitoramento, portas e rollback.

Health check da API em produção respondendo no navegador (`radar-enem-api.onrender.com`):

![Health check da API em produção](painel_recursos.png)

### Item 17 — Plano de backup e recuperação
Gold versionada no Git (cópia preservada, recriável pelo ETL); passo a passo "o que
fazer quando cair" para o ambiente de produção em `entrega/17_RUNBOOK_PRODUCAO.md`.
Recuperação validada no Chaos (MTTR 2 s).

### Item 18 — Limpeza de recursos ociosos
Laboratórios derrubados com `scripts/99_limpar.sh` após cada aula. Produção em plano
**Free** (Render + Vercel), sem instâncias de teste soltas, volumes órfãos ou serviços
pagos — o custo é zero por construção.
> ⬜ **Print do painel pendente.** O acesso ao painel administrativo da nuvem (Render/
> Vercel) depende do integrante responsável pela conta (João Paulo), ausente no momento.
> O print da lista de serviços será anexado assim que o acesso for restabelecido. A
> ausência de recursos ociosos é sustentada pelo uso exclusivo do plano Free e pela
> limpeza dos laboratórios via `99_limpar.sh`.

---

## Conferência final

| Bloco | Itens | Status |
|-------|-------|--------|
| 1 — Segurança/Redes/Observabilidade | 1–7 | ✅ completo, com prints |
| 2 — Desempenho | 8–12 | ✅ completo, com medições reais |
| 3 — Arquitetura/Persistência/Produção | 13–18 | ✅ 13–17 completos · ⬜ 18 (print do painel) |

- Repositório único, histórico versionado, **sem credenciais expostas** (Regra atendida).
- Contribuição individual preenchida — os 3 integrantes com commit próprio.
- URL pública e `/health` testados e ativos.
- **Pendência única:** print do painel da nuvem (Item 18), que depende do acesso do
  integrante responsável pela conta (ausente no momento). Demais itens completos.

> **Como exportar em PDF:** abrir este arquivo na pré-visualização de Markdown
> (VS Code / Codespace) e imprimir como PDF, ou usar a extensão "Markdown PDF".
> Gerar a partir da raiz do repositório para que todas as imagens sejam encontradas.
