# $ASHEM — Endgame health (latest run only)

Auto-generado por `scripts/health-report.sh`: SOLO la última entrada, se
sobrescribe cada run. Puente para monitoreo off-repo (Cowork) a prueba de
truncamiento por tamaño; el historial completo append-only vive en
`endgame-health.md`.

---

## Endgame health — 2026-12-26T13:27:53Z

**Semáforo:** 🟡
**Run revisado:** https://github.com/AshandEmber-Sol/-ASHEM/actions/runs/51954323650
**Harvest:** OK — total=2275334361566 burn=1516889574378 dev=758444787188 (2/3:1/3, residuo→quema); ledger +1 fila (sin duplicados)
**Circuit breaker:** OK — el mayor harvest del ciclo fue 0.0004% del supply (cap 10%)
**Buffer dinámico:** 639223270 vs 300227578 (300M + buffer 227578) — disparado: no
**Máquina de estados:** HARVEST_SPLIT (sin cambio de estado)
**Idempotencia:** recuperación detectada — HARVEST_SPLIT resume inflight total=2275334361566 dev_cut=758444787188
**Indexador:** ~1 llamada(s) getProgramAccounts (derivado del estado, sin contador vivo)
**Anomalía vs. falla de harvest conocida:** N/A
**Detalle libre:** cur_fee=150bps up_fee=n/abps vault_raw=2275334361566 mint_withheld=0; acumulado quemado=10778245024193322 dev=5389122512096644 (base units). Notas 🟡: run retomó un split en vuelo (resume inflight); verificar que no duplicó ni saltó.
