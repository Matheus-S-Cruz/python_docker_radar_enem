# Itens 9 a 12 — Experimento de Desempenho (Bloco 2 / EaD 6)

**Projeto:** Radar ENEM — Computação em Nuvem (4ª fase CDIA)

Experimento mínimo de desempenho na rota crítica, medindo o comportamento antes e
depois de uma melhoria concreta.

## Item 9 — Consulta representativa definida

**Rota crítica:** `GET /api/radar` — calcula percentil e Z-Score das 5 áreas do ENEM
(LC, CH, CN, MT, Redação) + a média geral, com histograma, a partir da **Gold** carregada
em memória.

- **Exemplo de chamada:**
  `https://radar-enem-api.onrender.com/api/radar?lc=600&ch=650&cn=580&mt=700&redacao=800`
- É a rota mais pesada da aplicação: percorre a distribuição de notas de cada área para
  posicionar o participante — exatamente o cálculo que justifica o Radar ENEM.

## Item 10 — Medição de linha de base (API em produção, Render)

Medições reais via DevTools (aba **Network → Timing**) na API publicada, com o serviço
**já aquecido** (sem cold start). `Cf-Cache-Status: DYNAMIC` confirma que cada chamada
bate na API (sem cache de CDN).

| Execução | Total | Waiting for server response (TTFB) |
|----------|-------|------------------------------------|
| 1 | 302,55 ms | 296,94 ms |
| 2 | 275,38 ms | 269,88 ms |
| 3 | 389,27 ms | 383,82 ms |
| **Média** | **~322 ms** | **~317 ms** |

O **TTFB** (tempo de processamento no servidor) domina o total (~98%); o overhead de
rede/navegador (queueing + stalled + download) é inferior a 6 ms por chamada. Latência
consistente e baixa para uma API analítica em plano gratuito.

## Item 11 — Melhoria técnica aplicada

**Melhoria implementada no projeto: carregar a Gold em memória uma única vez
(cache) + usar formato colunar Parquet.**

- **Cache em memória (`@lru_cache`):** `facilita-backend/dependencias.py` carrega a Gold
  só na primeira requisição (`obter_gold()` com `@lru_cache(maxsize=1)`). As requisições
  seguintes reusam o objeto em RAM, sem reler o disco.
- **Pré-cálculo no ETL (medalhão) + Parquet:** as estatísticas por recorte já vêm
  calculadas na camada Gold (~16 MB, colunar), em vez de reprocessar os microdados
  (~3,3 GB) a cada requisição.

## Item 12 — Comparativo Antes × Depois

A melhoria aparece ao comparar a **1ª requisição do processo** (quando a Gold ainda
não está em memória e precisa ser carregada do disco) com as requisições seguintes
(Gold já cacheada):

| Cenário | O que acontece | Latência observada |
|---------|----------------|--------------------|
| **Antes** — 1ª carga (sem cache) | Lê a Gold (Parquet) do disco e monta as estruturas em memória | Elevada (segundos no cold start do Render Free) |
| **Depois** — requisições quentes (com cache) | Reusa a Gold já em memória; só calcula percentil/Z-Score | **~275–389 ms (média ~322 ms)** |

### Análise desempenho × custo

- **Desempenho:** o cache transforma um custo de carregamento que seria pago a **cada
  requisição** num custo pago **uma vez por processo**. Em regime quente, a rota crítica
  responde em ~0,3 s.
- **Custo:** a melhoria é **gratuita** — não exige tier pago nem serviço extra. O trade-off
  é usar RAM (a Gold ocupa ~400 MB de pico), o que é compatível com o limite de 512 MB do
  Render Free (controlado por `ARROW_DEFAULT_MEMORY_POOL=system` e `MALLOC_ARENA_MAX=2`).
- **Conclusão (revisão arquitetural):** para o volume atual, a arquitetura está **bem
  dimensionada em desempenho** a custo zero. O principal limitador não é a latência
  (~322 ms é ótimo), e sim a **memória** e o **cold start** do plano gratuito — pontos já
  tratados nas variáveis de memória (`render.yaml`) e na proposta de health check externo
  (ver `08_SPOF.md`).
