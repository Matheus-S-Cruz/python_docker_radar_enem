# Item 14 — Arquitetura Final e Justificativa de Serviços

**Projeto:** Radar ENEM — Computação em Nuvem (4ª fase CDIA)

Diagrama único do ambiente implantado: entrada/proxy, backend, armazenamento,
segurança e monitoramento.

## Diagrama da arquitetura implantada

```mermaid
flowchart TD
    user([Usuário / navegador])

    subgraph vercel["Vercel — Hobby/Free (Frontend + Proxy)"]
      front["Front-end React + Vite<br/>facilita-enem-eta.vercel.app<br/>(arquivos estáticos via CDN)"]
    end

    subgraph render["Render — Web Service Free (Backend)"]
      api["API FastAPI (Uvicorn)<br/>radar-enem-api.onrender.com<br/>health: / &nbsp;·&nbsp; docs: /docs"]
      gold[("Camada Gold<br/>Parquet ~16 MB<br/>carregada em memória")]
    end

    user -->|HTTPS| front
    front -->|"/api/* (rewrite do vercel.json)"| api
    api -->|lê 1x e cacheia| gold

    note1["Segurança: HTTPS gerenciado (TLS)<br/>segredos em variáveis de ambiente<br/>sem banco/porta exposta"]
    note2["Monitoramento: logs do Render<br/>health check em / &nbsp;·&nbsp; métricas de CPU/RAM"]
    api -.-> note1
    api -.-> note2
```

## Fluxo de ponta a ponta

1. O usuário acessa o front no **Vercel** (`facilita-enem-eta.vercel.app`), servido por CDN.
2. O front chama a API por caminho **relativo** `/api/...`; o `vercel.json` **reescreve**
   para a API no Render — para o navegador, tudo vem do mesmo domínio (sem CORS).
3. A **API FastAPI** no Render carrega a **Gold** (Parquet) em memória na primeira
   requisição (`@lru_cache`) e calcula percentil/Z-Score.
4. Não há banco de dados exposto: a persistência é a Gold versionada, lida pelo serviço.

## Justificativa do provedor e do modelo de serviço

**Modelo escolhido: PaaS** (Render para a API, Vercel para o front).

| Critério | Decisão |
|----------|---------|
| Custo | US$ 0 (plano Free nos dois) — adequado ao escopo acadêmico |
| Deploy | Contínuo por Git (push → build), sem cliques manuais |
| Operação | Sem gerência de SO/VM, patching ou servidor web manual |
| TLS/HTTPS | Gerenciado automaticamente pelos dois provedores |

## Alternativas descartadas

| Alternativa | Por que foi descartada |
|-------------|------------------------|
| **VM pura (IaaS)** | Exigiria instalar e manter SO, servidor web, TLS e firewall manualmente — operação alta para um projeto pequeno. |
| **Serverless (FaaS)** | Cold start e limites de tempo/payload atrapalhariam o carregamento da Gold (~16 MB) em memória; pior ajuste para uma API que mantém estado em RAM. |
| **Container orquestrado (K8s)** | Complexidade e custo muito acima da necessidade (uma única API stateless leve). |

## Riscos técnicos (e mitigação)

- **Instância única no Render Free** (SPOF) → ver `08_SPOF.md`.
- **Cold start** por hibernação no Free → 1º acesso mais lento; aceitável no escopo.
- **Memória apertada** (Gold ~400 MB vs. 512 MB do Free) → variáveis `ARROW_DEFAULT_MEMORY_POOL=system` e `MALLOC_ARENA_MAX=2` reduzem o pico (ver `render.yaml`).
