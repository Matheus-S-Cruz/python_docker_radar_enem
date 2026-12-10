# Item 8 — Mapeamento de Pontos Únicos de Falha (SPOF)

**Projeto:** Radar ENEM — Computação em Nuvem (4ª fase CDIA)

Identificação dos pontos críticos da arquitetura implantada e proposta de mitigação
avaliada por custo × benefício.

## SPOFs na arquitetura atual

```mermaid
flowchart TD
    user([Usuário]) --> front["Front Vercel<br/>(CDN, multi-PoP)"]
    front --> api["API FastAPI<br/>Render Free<br/>INSTÂNCIA ÚNICA"]:::spof
    api --> gold[("Gold em memória<br/>mesma instância")]:::spof

    classDef spof fill:#ffe0e0,stroke:#c00,stroke-width:2px;
```

| # | Ponto único de falha | Impacto se cair | Probabilidade |
|---|----------------------|-----------------|---------------|
| 1 | **API em instância única** (Render Free, sem réplica) | Site sem cálculo de percentil/Z-Score — indisponibilidade total do backend | Média |
| 2 | **Cold start / hibernação** (Free dorme após inatividade) | 1º acesso lento (alguns segundos) após ociosidade | Alta (esperado) |
| 3 | **Gold acoplada à instância** (carregada em RAM do mesmo serviço) | Se a instância reinicia, recarrega a Gold (~400 MB) antes de responder | Média |
| 4 | **Dependência de provedor** (conta Render/Vercel) | Queda do provedor derruba a parte correspondente | Baixa |

> O **front no Vercel não é SPOF** relevante: é servido por CDN distribuída (multi-PoP),
> com alta disponibilidade embutida no plano.

## Propostas de mitigação (custo × benefício)

| SPOF | Mitigação possível | Custo | Benefício | Decisão para o escopo |
|------|--------------------|-------|-----------|------------------------|
| 1 — instância única | Subir de tier e rodar **2+ instâncias** atrás do balanceador do Render, ou multi-AZ | US$/mês (tier pago) | Remove a indisponibilidade total | **Adiar** — manter Free (custo 0); aceitável para carga acadêmica |
| 2 — cold start | **Health check externo** pingando `/` periodicamente para manter a instância "acordada" | US$ 0 (UptimeRobot free) | Elimina o cold start na prática | **Recomendado** — barato e eficaz |
| 3 — Gold em RAM | Gold já é pequena (~16 MB) e o carregamento usa `@lru_cache` (1x por processo) | — | Impacto já minimizado | **OK como está** |
| 4 — provedor | Documentar processo de redeploy (RUNBOOK) para recriar rápido em outro provedor | US$ 0 | Reduz MTTR em caso extremo | **Documentar** (ver RUNBOOK) |

## Conclusão

Para o escopo e o orçamento do projeto (plano gratuito), a mitigação com **melhor
custo × benefício** é o **health check externo** (SPOF #2) — custo zero e resolve o
problema mais frequente (cold start). A redundância de instâncias (SPOF #1) fica
**documentada como próximo passo** caso o Radar ENEM passe a ter tráfego sustentado
que justifique o custo de um tier pago.
