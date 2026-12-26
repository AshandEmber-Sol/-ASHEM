# $ASHEM — Endgame health (latest run only)

Auto-generado por `scripts/health-report.sh`: SOLO la última entrada, se
sobrescribe cada run. Puente para monitoreo off-repo (Cowork) a prueba de
truncamiento por tamaño; el historial completo append-only vive en
`endgame-health.md`.

---

## Endgame health — 2026-12-26T22:05:04Z

**Semáforo:** 🔴
**Run revisado:** https://github.com/AshandEmber-Sol/-ASHEM/actions/runs/52015386434
**Harvest:** OK — este estado (HARVEST_SPLIT) no ejecuta harvest
**Circuit breaker:** OK — sin harvest este ciclo, nada que evaluar contra el cap
**Buffer dinámico:** 639221753 vs 300227592 (300M + buffer 227592) — disparado: no
**Máquina de estados:** HARVEST_SPLIT (sin cambio de estado)
**Idempotencia:** OK — sin split en vuelo, vault drenado a 0
**Indexador:** ~2 llamada(s) getProgramAccounts (derivado del estado, sin contador vivo)
**Anomalía vs. falla de harvest conocida:** fallo no-atrapado durante la operación (post-lectura): unexpected failure (exit 1) at line 105: WSIG="$(spl-token withdraw-withheld-tokens "$VAULT" $srcs --include-mint | sig_of)"
**Detalle libre:** cur_fee=150bps up_fee=n/abps vault_raw=0 mint_withheld=0; acumulado quemado=10778245024193322 dev=5389122512096644 (base units). HALLAZGOS 🔴: el trap ERR disparó después de iniciar el ciclo (STATE=HARVEST_SPLIT): unexpected failure (exit 1) at line 105: WSIG="$(spl-token withdraw-withheld-tokens "$VAULT" $srcs --include-mint | sig_of)";endgame step outcome=failure.
