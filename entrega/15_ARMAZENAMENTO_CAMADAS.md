# Item 15 — Armazenamento, Camadas de Dados, Volumetria e Retenção

**Projeto:** Radar ENEM — Computação em Nuvem (4ª fase CDIA)

Arquitetura de dados em **medalhão** (raw → bronze → silver → gold → app), com a Gold
sendo a única camada lida pela aplicação em produção.

## Diagrama das camadas de dados

```mermaid
flowchart LR
    inep([INEP<br/>microdados ENEM<br/>2022 e 2023])

    subgraph etl["ETL — PySpark (local, sob demanda)"]
      raw["raw<br/>ZIP/CSV do INEP<br/>(~3,3 GB extraído)"]
      bronze["bronze<br/>CSV → Parquet<br/>(sem alterar conteúdo)"]
      silver["silver<br/>seleção de colunas,<br/>tipagem e validação"]
    end

    gold[("gold<br/>Parquet ~16 MB<br/>estatísticas por recorte<br/>VERSIONADA no Git")]
    app["app<br/>API FastAPI<br/>lê a Gold em memória"]

    inep --> raw --> bronze --> silver --> gold --> app
```

## Camadas, serviço de armazenamento e volumetria

| Camada | Conteúdo | Armazenamento | Volumetria | Versionada? |
|--------|----------|---------------|------------|-------------|
| `raw` | ZIP/CSV originais do INEP | Disco local durante o ETL | ZIP ~600 MB/ano · ~3,3 GB extraído | ❌ (`.gitignore`) |
| `bronze` | CSV → Parquet (fiel) | Disco local durante o ETL | Grande (intermediário) | ❌ (`.gitignore`) |
| `silver` | Colunas tipadas e validadas | Disco local durante o ETL | Intermediário | ❌ (`.gitignore`) |
| **`gold`** | Distribuições e estatísticas por recorte | **Git + disco do serviço (Render)** | **~16 MB** | ✅ `data/gold/` |
| `app` | Dados em memória (runtime) | RAM do serviço | ~400 MB de pico | — |

> A volumetria exata de cada execução é registrada em `etl/volumetria.json`.

## Serviço de armazenamento adotado

- **Gold:** arquivos **Parquet** (colunar) versionados em `data/gold/` no próprio
  repositório. No deploy, o Render clona o repositório, então a Gold já vai junto —
  a API não precisa de banco nem de storage externo.
- **Por que Parquet:** formato colunar, compacto (~16 MB) e rápido de ler em memória
  com pandas/pyarrow; dispensa um banco de dados para consultas analíticas agregadas.

## Política de retenção

| Camada | Retenção |
|--------|----------|
| `raw`/`bronze`/`silver` | **Não retidas** — descartáveis; recriáveis pelo ETL a partir dos microdados do INEP. |
| `gold` | **Retida e versionada** no Git (histórico por commit). Regerada apenas ao incluir nova edição do ENEM. |

## Controle de acesso

- A Gold é **somente leitura** em produção (a API só lê; nunca escreve).
- Na Matriz IAM (Item 4), a App Service Account tem acesso de leitura; `DROP`/`DELETE`/
  `UPDATE` e escrita em disco são negados explicitamente.

## Custo de persistência

- **Gold (~16 MB no Git + disco do Render Free):** US$ 0 — cabe folgado no plano gratuito.
- Sem banco gerenciado, sem bucket de objeto pago, sem snapshot → **sem custo de
  armazenamento recorrente**. O único "custo" é a RAM do serviço ao carregar a Gold
  (controlado pelas variáveis de memória no `render.yaml`).
