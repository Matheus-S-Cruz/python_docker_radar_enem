# Relatório — Operação Blindagem & War Room (Aula 13 + Aula 15)

**Projeto:** Radar ENEM — Computação em Nuvem (4ª fase CDIA)
**Bloco 1 do Checklist Unificado:** Itens 1 a 7 (EaD 4 e EaD 5)
**Grupo:** _preencher_  **Data:** _preencher_

> Modelo para a equipe preencher durante a aula. As tabelas em branco viram evidência do PDF final.

---

## Fase 1 — Operação Blindagem (Itens 1 a 4)

### Item 3 — Caça às Chaves e Shift-Left

- **Varredura do histórico (gitleaks):** _resultado — limpo / N achados_ (print `01_gitleaks_limpo.png`).
- **Pre-commit instalado:** _sim/não_ — `scripts/02_instalar_hook.sh`.
- **Prova de Fogo (commit falso):** _commit BLOQUEADO?_ (print `02_commit_bloqueado.png`).
- **`.env` protegido:** saída de `git check-ignore -v war-room/.env` → _colar aqui_.

**Plano de Correção (se houver segredo real no histórico):**

| Credencial encontrada | Onde (commit/arquivo) | Revogada? | Ação de limpeza (filter-repo/BFG) |
|-----------------------|-----------------------|-----------|-----------------------------------|
| _n/d_                 |                       |           |                                   |

### Itens 1 e 2 — Portas, Redes e Camadas Docker

- **Teste negativo (host → banco/cache):** 5432 → _BLOQUEADO/ABERTO_ · 6379 → _BLOQUEADO/ABERTO_.
- **Rede interna:** `radar-back` com `Internal=true`? _sim/não_.
- **Camadas da imagem (`docker history`):** _nenhum segredo encontrado?_ _sim/não_.
- Prints: `03_portas_isolamento.png`, `04_camadas_limpa.png`.

### Item 4 — Matriz de Permissões IAM (menor privilégio)

| Identidade / Papel | Responsável | Recursos Autorizados | Acesso Mínimo | Negado Explicitamente (Deny) |
|--------------------|-------------|----------------------|---------------|------------------------------|
| Admin / Ops | _integrante_ | Provedor nuvem, segredos e deploy | Gerenciar deploy e variáveis | Alterar/apagar dados brutos do ENEM |
| Dev Backend | _integrante_ | Repositório GitHub e logs | Push em branch e leitura de logs | Acesso direto ao banco de produção e segredos |
| Eng. de Dados | _integrante_ | Camadas `raw` e `processed` | Leitura e escrita de datasets | Alterar firewall, políticas IAM ou billing |
| App Service Account (`radar-backend`) | Serviço automatizado | Banco / camada `analytics` | Somente leitura (`SELECT`) | `DROP`, `DELETE`, `UPDATE` e escrita em disco |

**Regra de Deny explícito (6–10 linhas):** ver `war-room/iam/policy_deny_explicito.json`.
Resumo: mesmo com permissão ampla, nenhum desenvolvedor pode `DeleteDBInstance`/`DeleteDBCluster`
do `radar-enem-*` nem `DeleteBucket`/`DeleteObject` do bucket `radar-enem-processed` — o `Deny`
sempre vence o `Allow`.

**Auditoria anti-BOLA (OWASP API1) — até 3 linhas:**
_Rotas revisadas: `/`, `/health`, `/status`, `/nota/<n>`, `/erro`. Não há rota de debug/admin nem
exportação bruta sem autenticação; `/status` expõe apenas configuração não sensível (nunca
segredos). Ação tomada: ______._

---

## Fase 2 — War Room (Itens 5 a 7)

### Item 5 — Telemetria sob carga (repouso × rajada de 200 reqs)

| Métrica Coletada | Repouso (sem carga) | Durante Rajada (200 reqs) | Diagnóstico Técnico |
|------------------|---------------------|---------------------------|---------------------|
| CPU (%) | | | |
| Memória RAM (Usada / Limite) | | | |
| NET I/O | | | |
| Latência Média / p95 (ms) | — | | |
| HTTP (2xx / 4xx / 5xx) | — | | |

- Saída do `teste_carga_obs.py`: _colar "Status HTTP (famílias)" e a linha de Média/p95/Max_.
- Logs reais (sucesso + erro `/erro`): print `07_logs_erro.png`.

### Itens 5 e 6 — Chaos Engineering + Alerta

**Relatório do incidente:**

| Campo | Registro da equipe |
|-------|--------------------|
| Falha injetada (A/B/C) | |
| Sintoma observado (`curl /health`, `docker ps`) | |
| Causa raiz (linha de log / `inspect` que comprovou) | |
| Ação de recuperação aplicada | |
| MTTR (detecção → recuperação) | _s_ |

**Especificação do Alerta Operacional (Item 6):**

| Campo do Alerta | Especificação (Radar ENEM) |
|-----------------|-----------------------------|
| Métrica monitorada (RAM %, p95, HTTP 5xx, /health) | |
| Limiar / gatilho e janela (ex.: RAM > 85% por 5 min) | |
| Impacto esperado no usuário | |
| Ação de resposta imediata ("o que fazer quando cair?") | |

### Item 7 — Auditoria FinOps

Diagnóstico de dimensionamento (com base no Item 5): _super / sub / adequado_ — justifique.

| Serviço / Recurso | Camada | Tier / Config. | Custo/Mês | Risco de Ociosidade | Medida de Contenção |
|-------------------|--------|----------------|-----------|---------------------|---------------------|
| | | | | | |
| | | | | | |

- **Gatilho de alerta de orçamento:** _ex.: 70% do teto mensal_.
- **≥ 2 riscos de cobrança invisível:** _ex.: instância ociosa 24/7, snapshot órfão, egress, tier excessivo_.

---

## Tabela de Contribuição Individual

| Integrante | Contribuição (commit/arquivo) | Evidência |
|-----------|-------------------------------|-----------|
| | | |
| | | |
| | | |
