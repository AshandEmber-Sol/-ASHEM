# $ASHEM — Endgame health (latest run only)

Auto-generado por `scripts/health-report.sh`: SOLO la última entrada, se
sobrescribe cada run. Puente para monitoreo off-repo (Cowork) a prueba de
truncamiento por tamaño; el historial completo append-only vive en
`endgame-health.md`.

---

## Endgame health — 2026-12-29T20:10:42Z

**Semáforo:** 🟡
**Run revisado:** https://github.com/AshandEmber-Sol/-ASHEM/actions/runs/52603946003
**Harvest:** OK — total=875400447 burn=583600298 dev=291800149 (2/3:1/3, residuo→quema); ledger +1 fila (sin duplicados)
**Circuit breaker:** OK — el mayor harvest del ciclo fue 0.0000% del supply (cap 10%)
**Buffer dinámico:** 634529432 vs 303637645 (300M + buffer 3637645) — disparado: no
**Máquina de estados:** HARVEST_SPLIT (sin cambio de estado)
**Idempotencia:** recuperación detectada — HARVEST_SPLIT resume inflight total=875400447 dev_cut=291800149
**Indexador:** ~1 llamada(s) getProgramAccounts (derivado del estado, sin contador vivo)
**Anomalía vs. falla de harvest conocida:** N/A
**Detalle libre:** cur_fee=150bps up_fee=n/abps vault_raw=0 mint_withheld=0; acumulado quemado=15470566688307726 dev=7735283344153846 (base units). Notas 🟡: run retomó un split en vuelo (resume inflight); verificar que no duplicó ni saltó.
