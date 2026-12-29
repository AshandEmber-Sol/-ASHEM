# $ASHEM — Endgame health (latest run only)

Auto-generado por `scripts/health-report.sh`: SOLO la última entrada, se
sobrescribe cada run. Puente para monitoreo off-repo (Cowork) a prueba de
truncamiento por tamaño; el historial completo append-only vive en
`endgame-health.md`.

---

## Endgame health — 2026-12-29T07:25:22Z

**Semáforo:** 🔴
**Run revisado:** https://github.com/AshandEmber-Sol/-ASHEM/actions/runs/52472556960
**Harvest:** FALLO — HARVEST_SPLIT vault not drained (=583600298)
**Circuit breaker:** OK — sin harvest este ciclo, nada que evaluar contra el cap
**Buffer dinámico:** 634529432 vs 303723547 (300M + buffer 3723547) — disparado: no
**Máquina de estados:** HARVEST_SPLIT (sin cambio de estado)
**Idempotencia:** split-inflight presente al terminar — plan de split sin cerrar
**Indexador:** ~2 llamada(s) getProgramAccounts (derivado del estado, sin contador vivo)
**Anomalía vs. falla de harvest conocida:** recurrencia — reapareció 'vault not drained' (era el bug de dust f64 del run #37)
**Detalle libre:** cur_fee=150bps up_fee=n/abps vault_raw=0 mint_withheld=0; acumulado quemado=15470566104707428 dev=7735283052353697 (base units). HALLAZGOS 🔴: ERROR reportado por endgame.sh: HARVEST_SPLIT vault not drained (=583600298);recurrencia de la falla conocida: vault not drained;endgame step outcome=failure. Notas 🟡: state/split-inflight sigue presente tras el run; próximo ciclo debe retomarlo.
