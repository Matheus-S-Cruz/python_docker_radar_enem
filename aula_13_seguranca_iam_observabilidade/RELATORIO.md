# Relatório — Operação Blindagem & War Room (Aula 13 + Aula 15)

**Projeto:** Radar ENEM — Computação em Nuvem (4ª fase CDIA)
**Bloco 1 do Checklist Unificado:** Itens 1 a 7 (EaD 4 e EaD 5)
**Grupo:** Matheus Silva da Cruz, Nicolas André Krause de Mello e João Paulo Araujo Cappeletti
**Data:** ⬜ _preencher na entrega_

> Partes que dependem de decisão de projeto já estão preenchidas. Os campos marcados
> com **⬜ [PREENCHER AO RODAR]** exigem a execução real dos scripts num ambiente com
> Docker — cole aí o número/saída de verdade (não há como simular honestamente o
> `docker stats`, o teste de portas ou o MTTR).

---

## Fase 1 — Operação Blindagem (Itens 1 a 4)

### Item 3 — Caça às Chaves e Shift-Left

- **Varredura do histórico (gitleaks):** ⬜ [PREENCHER AO RODAR `scripts/01_auditar_segredos.sh`] — resultado esperado: **limpo (0 leaks)**; nenhuma credencial real foi commitada neste repositório. Print `01_gitleaks_limpo.png`.
- **Pre-commit instalado:** sim — `scripts/02_instalar_hook.sh` grava o gancho em `.git/hooks/pre-commit` com `gitleaks protect --staged` (cai para o gitleaks via Docker quando não há binário local).
- **Prova de Fogo (commit falso):** ⬜ [PREENCHER AO RODAR `scripts/03_prova_de_fogo.sh`] — resultado esperado: **commit BLOQUEADO** ao tentar versionar a chave fictícia `AWS_SECRET=AKIAIOSFODNN7EXAMPLE`. Print `02_commit_bloqueado.png`.
- **`.env` protegido:** ⬜ [COLAR a saída de `git check-ignore -v war-room/.env`] — esperado: a regra do `.gitignore` casa com `war-room/.env`, confirmando que o arquivo de segredos está fora do versionamento.

**Plano de Correção (se houver segredo real no histórico):**

| Credencial encontrada | Onde (commit/arquivo) | Revogada? | Ação de limpeza (filter-repo/BFG) |
|-----------------------|-----------------------|-----------|-----------------------------------|
| Nenhuma (varredura limpa) | — | — | Não aplicável. Caso a varredura acuse algo, revogar a chave no provedor e reescrever o histórico com `git-filter-repo` (ou BFG) seguido de `git gc --prune=now --aggressive`. |

### Itens 1 e 2 — Portas, Redes e Camadas Docker

- **Teste negativo (host → banco/cache):** ⬜ [PREENCHER AO RODAR `scripts/04_auditar_portas_camadas.sh`] — esperado: 5432 → **BLOQUEADO (OK)** · 6379 → **BLOQUEADO (OK)**. No `docker-compose.yml`, nem o `db` nem o `cache` publicam `ports:`, então não há como alcançá-los a partir do host.
- **Rede interna:** `radar-back` com `Internal=true`? **sim** — declarada como `internal: true` no compose; só a app (`radar`) fica também na `radar-front` e publica a única porta (5000).
- **Camadas da imagem (`docker history`):** ⬜ [PREENCHER AO RODAR] — esperado: **nenhum segredo encontrado**. O `Dockerfile` não usa `ENV`/`ARG` com credenciais; os segredos entram só em runtime via `env_file`.
- Prints: `03_portas_isolamento.png`, `04_camadas_limpa.png`.

### Item 4 — Matriz de Permissões IAM (menor privilégio)

| Identidade / Papel | Responsável | Recursos Autorizados | Acesso Mínimo | Negado Explicitamente (Deny) |
|--------------------|-------------|----------------------|---------------|------------------------------|
| Admin / Ops | Matheus Silva da Cruz | Provedor nuvem, segredos e deploy | Gerenciar deploy e variáveis | Alterar/apagar dados brutos do ENEM |
| Dev Backend | Nicolas André Krause de Mello | Repositório GitHub e logs | Push em branch e leitura de logs | Acesso direto ao banco de produção e segredos |
| Eng. de Dados | João Paulo Araujo Cappeletti | Camadas `raw` e `processed` | Leitura e escrita de datasets | Alterar firewall, políticas IAM ou billing |
| App Service Account (`radar-backend`) | Serviço automatizado | Banco / camada `analytics` | Somente leitura (`SELECT`) | `DROP`, `DELETE`, `UPDATE` e escrita em disco |

**Regra de Deny explícito (6–10 linhas):** ver `war-room/iam/policy_deny_explicito.json`.
Resumo: mesmo com permissão ampla, nenhum desenvolvedor pode `DeleteDBInstance`/`DeleteDBCluster`
do `radar-enem-*` nem `DeleteBucket`/`DeleteObject` do bucket `radar-enem-processed` — o `Deny`
sempre vence o `Allow`.

**Auditoria anti-BOLA (OWASP API1) — até 3 linhas:**
Rotas revisadas: `/`, `/health`, `/status`, `/nota/<n>`, `/erro`. Não há rota de debug, administração
ou exportação bruta acessível sem autenticação; `/status` e `/health` expõem apenas configuração não
sensível (ambiente, versão, região e *flags* de "configurado?"), nunca os valores de segredos.
**Ação tomada:** nenhuma correção necessária — o `/health` já foi revisado para não devolver o valor
de `DATABASE_URL`/`SECRET_KEY`, apenas se foram injetados (`true/false`).

---

## Fase 2 — War Room (Itens 5 a 7)

### Item 5 — Telemetria sob carga (repouso × rajada de 200 reqs)

> Medições reais coletadas com `scripts/05_observabilidade.sh` (container `radar-enem`,
> rajada de 200 reqs / 10 threads). Limite de RAM do host no Codespace: ~7,76 GiB.

| Métrica Coletada | Repouso (sem carga) | Durante Rajada (200 reqs) | Diagnóstico Técnico |
|------------------|---------------------|---------------------------|---------------------|
| CPU (%) | 0,01% | 0,01% | App extremamente leve; a rajada não gera pressão de CPU mensurável. |
| Memória RAM (Usada / Limite) | 26,52 MiB / 7,76 GiB (0,33%) | 27,17 MiB / 7,76 GiB (0,34%) | RAM praticamente estável entre repouso e carga (+0,65 MiB) = sem *leak* de memória. |
| NET I/O | 3,19 kB / 252 B | 122 kB / 127 kB | Cresce proporcional às 200 requisições; coerente com o volume do teste. |
| Latência Média / p95 (ms) | — | Média 16,7 ms · p95 29,7 ms · Máx 42,3 ms | Latência baixa e cauda curta (p95 ≈ 30 ms); p95 usado como base do limiar de alerta (Item 6). |
| HTTP (2xx / 4xx / 5xx) | — | 2xx: 100 · 4xx: 50 · 5xx: 50 | 50% em 2xx (`/` e `/health`) e 50% em 4xx/5xx (rota 404 + `/erro`), comprovando observabilidade sob erro. |

- Saída do `teste_carga_obs.py`: `Status HTTP (famílias): {'2xx': 100, '4xx': 50, '5xx': 50, 'falha(0)': 0}` · `Média: 16.7 ms | p95: 29.7 ms | Máx: 42.3 ms`.
- Logs reais (sucesso + erro `/erro`): aparecem linhas `GET / -> 200`, `GET /rota-inexistente-404 -> 404` e `ERROR | GET /erro -> 500 (falha proposital...)`. Print `07_logs_erro.png`.

### Itens 5 e 6 — Chaos Engineering + Alerta

**Relatório do incidente:**

> ⬜ [PREENCHER AO RODAR `scripts/06_chaos.sh`] — o exemplo abaixo assume a **Falha C (crash/OOM)**;
> ajuste conforme a falha que o sabotador injetar (A = queda de rede/502, B = congelamento/timeout).

| Campo | Registro da equipe |
|-------|--------------------|
| Falha injetada (A/B/C) | ⬜ _ex.: C — crash (`docker stop` / `--memory` insuficiente)_ |
| Sintoma observado (`curl /health`, `docker ps`) | ⬜ _ex.: `/health` sem resposta (connection refused); container fora de `docker ps`_ |
| Causa raiz (linha de log / `inspect` que comprovou) | ⬜ _ex.: `docker inspect` → `State.Status=exited`, `OOMKilled=true`, `ExitCode=137`_ |
| Ação de recuperação aplicada | ⬜ _ex.: `docker start radar-enem` (ou `network connect` / `unpause` conforme a falha)_ |
| MTTR (detecção → recuperação) | ⬜ _s (medido pelo script)_ |

**Especificação do Alerta Operacional (Item 6):**

| Campo do Alerta | Especificação (Radar ENEM) |
|-----------------|-----------------------------|
| Métrica monitorada | Disponibilidade via `/health` (HTTP != 200) e taxa de erro HTTP 5xx |
| Limiar / gatilho e janela | `/health` falhando por **> 1 min**, **ou** taxa de 5xx **> 5%** das requisições numa janela de **5 min** |
| Impacto esperado no usuário | Site do Radar ENEM indisponível ou retornando erro: o participante não consegue calcular percentil/Z-Score |
| Ação de resposta imediata | Checar `docker ps` + `docker logs --tail 50 radar-enem` + `docker inspect` (status/OOM/exit), subir o serviço (`docker start`/`compose up -d`) e confirmar `GET /health = 200`; registrar MTTR |

### Item 7 — Auditoria FinOps

**Diagnóstico de dimensionamento (com base no Item 5):** no laboratório, a app
provou-se **muito leve** — CPU ~0,01% e RAM ~27 MiB mesmo sob a rajada de 200 reqs,
com p95 de ~30 ms. Se a arquitetura de produção fosse dimensionada só por esse perfil,
estaria **superdimensionada**. Porém, a API real de produção carrega a **Gold em memória**
(~400 MB de pico) contra o limite de **512 MB do plano Free do Render**: aí a folga fica
**apertada** e o fator crítico passa a ser a **memória**, não a CPU. O plano Free ainda
hiberna por inatividade (cold start no 1º acesso). Conclusão: **CPU superdimensionada,
memória levemente subdimensionada** — o ajuste de custo deve olhar RAM e cold start, não CPU.

| Serviço / Recurso | Camada | Tier / Config. | Custo/Mês | Risco de Ociosidade | Medida de Contenção |
|-------------------|--------|----------------|-----------|---------------------|---------------------|
| Render Web Service (API FastAPI) | Backend | Free (512 MB RAM, hiberna por inatividade) | US$ 0 | Instância "ligada" 24/7 ao subir de tier; dormindo gera cold start no 1º acesso | Manter Free enquanto o pico couber em 512 MB; subir de tier só com dado de uso real; monitorar RAM |
| Vercel (hospedagem do front React) | Frontend | Hobby/Free (CDN + build) | US$ 0 | Builds e banda de saída (egress) em excesso se o tráfego crescer | Acompanhar banda no painel; o Vite já gera assets estáticos leves |

- **Gatilho de alerta de orçamento:** alertar ao atingir **70% do teto mensal** definido (ex.: num teto hipotético de US$ 25/mês de um tier pago, alerta em ~US$ 17,50) — enquanto tudo é Free, o "teto" é o limite de RAM/banda do plano gratuito.
- **≥ 2 riscos de cobrança invisível:** (1) **instância ociosa 24/7** ao migrar o Render para tier pago sem necessidade real; (2) **tráfego de saída / egress** e builds no Vercel se o acesso disparar no lançamento. (Bônus: snapshot/volume órfão de banco caso venha a existir um Postgres gerenciado no futuro.)

---

## Tabela de Contribuição Individual

> ⬜ Cada integrante registra ao menos **um commit próprio** (rastreabilidade individual do roteiro).

| Integrante | Contribuição (commit/arquivo) | Evidência |
|-----------|-------------------------------|-----------|
| Matheus Silva da Cruz | Estrutura da Aula 13 (war-room): `docker-compose.yml`, app Flask, Dockerfile, scripts 01–06 e policy IAM | Commits da branch `aula-13-seguranca-iam-observabilidade` |
| Nicolas André Krause de Mello | Preenchimento do `RELATORIO.md` (Matriz IAM, anti-BOLA, alerta operacional e tabela FinOps) | Este commit (`docs/relatorio-aula13-war-room`) |
| João Paulo Araujo Cappeletti | ⬜ _registrar um commit próprio (ex.: ajuste no `.env.example`, no `teste_carga_obs.py` ou nas evidências)_ | ⬜ |
