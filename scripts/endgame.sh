#!/usr/bin/env bash
# =============================================================================
# $ASHEM guard - full lifecycle of the fee mechanism in one public script,
# including its own termination. Runs on a cron (GitHub Actions): one action
# per run, state derived from REAL on-chain data (never trusts local state).
#
# FEE SPLIT: the 1.5% transfer fee is collected (harvest) and SPLIT:
#   burn_cut = 2/3  -> burned (supply drops, drives scarcity toward the floor)
#   dev_cut  = 1/3  -> transferred to the dev wallet (transparent, on-chain)
# Rounding rule (citable): dev_cut = floor(total/3); the remainder goes to
# burn_cut. Rounding ALWAYS favors the burn, never the dev.
# The dev wallet is a DESTINATION, not an authority: signs nothing, has no
# power over the mint, only receives. No new key was introduced for the split
# - the existing withdraw-withheld authority does the harvest.
# Note: burns are fee-free, so supply drops by EXACTLY burn_cut. The dev
# transfer pays the standard 1.5% like any holder (fee withheld in the dev
# account, re-collected next cycle). No exemptions.
#
# States (names appear literally in logs and public posts):
#   IDLE                supply above trigger, nothing withheld to collect
#   HARVEST_SPLIT       collect withheld, send 1/3 to dev, burn 2/3
#   SET_FEE_ZERO        floor+buffer reached: schedule transfer fee -> 0 bps
#   WAIT_SWITCHOVER     0 bps scheduled, waiting epoch switchover (~2 epochs)
#   FINAL_HARVEST_SPLIT last collect+split before revoking (fee already 0)
#   REVOKE_WITHDRAW     revoke withheld-withdraw authority (permanent)
#   REVOKE_FEE_CONFIG   revoke transfer-fee-config authority (permanent)
#   PUBLISH_PROOF       write ENDGAME.md (totals, signatures, mint state)
#   DONE                keys are dead, mechanism finished
#
# Ordering invariant: FINAL_HARVEST_SPLIT strictly before REVOKE_WITHDRAW, or
# residual withheld fees are locked forever. When the fee reaches 0% and the
# keys are revoked, the dev flow dies with the burn - same death date.
#
# Split idempotency: the two money moves (dev transfer, burn) are resumable.
# A run may die between them; the next run reads the vault balance on-chain
# (== total means the dev transfer is still pending) and finishes the missing
# move, never duplicating. The burn uses the ALL keyword, so the vault always
# drains to exactly 0. The plan (total/dev_cut) is recorded in state/.
# =============================================================================
set -Eeuo pipefail   # -E: ERR trap is inherited by functions (see trap below)

MINT="${ASHEM_MINT:?export ASHEM_MINT=<mint address>}"
VAULT="${ASHEM_VAULT:?export ASHEM_VAULT=<dedicated fee-collection token account>}"
DEV_WALLET="${ASHEM_DEV_WALLET:?export ASHEM_DEV_WALLET=<dev wallet, receives 1/3>}"
TOKEN22="TokenzQdBNbLqP5VEhdkAS6EPFLC1PHnBqCXEpPxuEb"
UNIT=1000000000                 # 10^decimals (decimals = 9)

FLOOR=300000000                 # hard floor (UI): supply must never END below this
BUFFER_DAYS=5                   # switchover takes up to ~4.5 days on mainnet
DEFAULT_DAILY_BURN=1500000      # conservative fallback until history exists
STATE_DIR="${STATE_DIR:-state}"
HISTORY="$STATE_DIR/supply-history.csv"   # unix_ts,supply - public, committed
LEDGER="$STATE_DIR/harvest-ledger.csv"    # ts,total,burn,dev,burn_sig,dev_sig (burn/dev = real on-chain amounts)
INFLIGHT="$STATE_DIR/split-inflight"      # in-progress split plan (idempotency)
LOGF="$STATE_DIR/endgame-log.txt"         # every decision + signature - public
PROOF="${PROOF_FILE:-ENDGAME.md}"

mkdir -p "$STATE_DIR"
log() { echo "$(date -u +%FT%TZ) $*" | tee -a "$LOGF"; }
# Diagnosability: any UNCAUGHT failure (e.g. a transient RPC blip during the
# early on-chain reads, before the first STATE log) writes a structured ABORT to
# the public log, so the health report can classify it instead of seeing a bare
# "failure with no ABORT/ERROR". Deliberate `log "ABORT/ERROR..."; exit 1` paths
# below are unaffected (exit does not trigger ERR); handled failures (|| true,
# conditions) do not trigger it either.
trap 'rc=$?; log "ABORT: unexpected failure (exit $rc) at line ${LINENO}: ${BASH_COMMAND}"' ERR
sig_of() { awk '/^Signature:/{print $2; exit}'; }
# Transient-safe RPC GET (reads only — safe to repeat). Retries on transient curl
# -f failures: HTTP >=400 such as a Helius rate-limit or 5xx (the exit-22 that
# killed a split mid-way 2026-09-10) and connection hangs (bounded by --max-time).
# Up to 5x with backoff. Diagnostics go to the log FILE, never stdout, so command
# substitution stays clean. Returns non-zero after exhausting retries (the ERR
# trap then surfaces it with the caller's line — same as before, just later).
rpc_get() {  # $1 = RPC url, $2 = JSON-RPC body
  local n=0 resp
  while :; do
    if resp="$(curl -sf --max-time 30 "$1" -H 'Content-Type: application/json' -d "$2")"; then
      printf '%s' "$resp"; return 0
    fi
    n=$(( n + 1 )); (( n >= 5 )) && { printf '%s rpc_get: RPC read failed after %d attempts\n' "$(date -u +%FT%TZ)" "$n" >>"$LOGF"; return 1; }
    printf '%s rpc_get retry %d/5 (transient RPC HTTP error)\n' "$(date -u +%FT%TZ)" "$n" >>"$LOGF"
    sleep $(( n * 3 ))
  done
}
acct_raw() { rpc_get "$RPC" '{"jsonrpc":"2.0","id":1,"method":"getTokenAccountBalance","params":["'"$1"'",{"commitment":"confirmed"}]}' | jq -r '.result.value.amount // "0"'; }
raw_to_ui() { local r="$1"; printf '%d.%09d' "$(( r / UNIT ))" "$(( r % UNIT ))"; }

# token accounts of this mint still holding withheld fees (jsonParsed RPC scan)
withheld_sources() {
  rpc_get "$INDEXER_RPC" '{"jsonrpc":"2.0","id":1,"method":"getProgramAccounts","params":["'"$TOKEN22"'",{"commitment":"confirmed","encoding":"jsonParsed","filters":[{"memcmp":{"offset":0,"bytes":"'"$MINT"'"}}]}]}' |
  jq -r '.result[] | select([.account.data.parsed.info.extensions[]? | select(.extension=="transferFeeAmount") | (.state.withheldAmount // 0 | tonumber)] | add > 0) | .pubkey'
}

# A confirmed tx can be followed by a stale balance read (another RPC node answering
# a moment behind; prod run 2026-12-29 reported "vault not drained" after a burn that
# had landed). Re-read until the balance drops below $1; prints the last value read.
vault_below() {
  local limit="$1" v n
  for n in 1 2 3 4 5 6 7 8; do
    v="$(acct_raw "$VAULT")"
    if (( v < limit )); then break; fi
    sleep "${SETTLE_SLEEP:-3}"
  done
  printf '%s' "$v"
}

# harvest all withheld into the vault, then split it 2/3 burn : 1/3 dev.
# Idempotent: uses state/split-inflight for the plan and the on-chain vault
# balance as the source of truth for which move still needs doing.
do_split() {
  local ctx="$1" srcs vraw total dev_cut dev_sig burn_sig burn_amt dev_amt done_dev="" done_burn=""
  if [[ -f "$INFLIGHT" ]]; then
    read -r total dev_cut done_dev done_burn _ < "$INFLIGHT"
    log "$ctx resume inflight total=$total dev_cut=$dev_cut"
  else
    srcs="$(withheld_sources || true)"
    if [[ -n "$srcs" || "${MINT_WITHHELD:-0}" -ne 0 ]]; then
      WSIG="$(spl-token withdraw-withheld-tokens "$VAULT" $srcs --include-mint | sig_of)"
      log "$ctx harvest ok withdraw_sig=$WSIG"
    fi
    vraw="$(acct_raw "$VAULT")"
    if [[ "${vraw:-0}" -eq 0 ]]; then log "$ctx nothing to split (vault empty)"; return 0; fi
    total="$vraw"; dev_cut=$(( total / 3 ))
    if (( total > SUPPLY * UNIT / 10 )); then log "ABORT: $ctx total=$total exceeds 10% of supply - the vault must be a DEDICATED fee-only account, never the treasury. No tokens moved."; exit 1; fi
    printf '%s %s\n' "$total" "$dev_cut" > "$INFLIGHT"
    log "$ctx planned total=$total dev_cut=$dev_cut (rounding favors burn)"
  fi

  # 1/3 to dev. Idempotent: the vault balance == total iff the dev move has not
  # happened yet (a nonzero transfer strictly lowers it); a resumed run skips it.
  # A signature already saved in the plan also proves the move is done.
  vraw="$(acct_raw "$VAULT")"; dev_sig="${done_dev:-already}"
  if (( dev_cut > 0 )) && [[ -z "$done_dev" && "$vraw" -eq "$total" ]]; then
    dev_sig="$(spl-token transfer "$MINT" "$(raw_to_ui "$dev_cut")" "$DEV_WALLET" --from "$VAULT" --fund-recipient --allow-unfunded-recipient | sig_of)"
    printf '%s %s %s\n' "$total" "$dev_cut" "$dev_sig" > "$INFLIGHT"
    vraw="$(vault_below "$total")"
    (( vraw < total )) || { log "ERROR: $ctx dev transfer not visible yet (vault=$vraw) - next run resumes"; exit 1; }
  fi

  # Burn EVERYTHING remaining with the ALL keyword: exact, no decimal/f64 round-trip.
  # A precomputed burn_cut string occasionally lost 1 base unit to f64 truncation and
  # left the vault undrained (prod run #37). Any dust the dev transfer rounded off stays
  # here and is burned - "rounding always favors the burn". burn_amt/dev_amt are the REAL
  # on-chain amounts, so the ledger reflects reality and burn_amt + dev_amt == total.
  burn_amt="$vraw"; dev_amt=$(( total - burn_amt )); burn_sig="${done_burn:-already}"
  if (( burn_amt > 0 )); then
    burn_sig="$(spl-token burn "$VAULT" ALL | sig_of)"
    printf '%s %s %s %s\n' "$total" "$dev_cut" "$dev_sig" "$burn_sig" > "$INFLIGHT"
    vraw="$(vault_below 1)"
  else
    # Resumed after both moves landed: the empty vault can't tell them apart, the plan can.
    dev_amt="$dev_cut"; burn_amt=$(( total - dev_cut ))
  fi

  [[ "${vraw:-0}" -eq 0 ]] || { log "ERROR: $ctx vault not drained (=$vraw)"; exit 1; }
  rm -f "$INFLIGHT"
  echo "$(date -u +%FT%TZ),$total,$burn_amt,$dev_amt,$burn_sig,$dev_sig" >> "$LEDGER"
  log "$ctx ok total=$total burn=$burn_amt dev=$dev_amt burn_sig=$burn_sig dev_sig=$dev_sig new_supply=$(spl-token supply "$MINT")"
}

# ---- RPC warm-up ------------------------------------------------------------
# Scheduled runs occasionally hit a transient RPC/network blip on the very first
# read and die before any structured log (seen 2026-08-17, 2026-09-10: run fails
# in ~30s with no ABORT/ERROR). Retry a cheap read up to 5x with backoff so a
# momentary blip no longer skips a whole 6h cycle. A genuine outage still fails
# afterward on the real reads, now caught by the ERR trap above. This is a plain
# condition (no set -e / ERR trap), so the retries stay silent to the trap.
for i in 1 2 3 4 5; do
  if spl-token supply "$MINT" >/dev/null 2>&1; then break; fi
  log "rpc warmup retry $i/5 (transient RPC/network)"
  [[ $i -lt 5 ]] && sleep $(( i * 5 ))
done

# ---- on-chain reads ---------------------------------------------------------
INFO="$(spl-token display "$MINT")"
SUPPLY="$(spl-token supply "$MINT" | cut -d. -f1)"
CUR_FEE="$(awk -F': *' '/Current fee/{gsub(/bps/,"",$2); print $2}' <<<"$INFO")"
UP_FEE="$(awk -F': *' '/Upcoming fee/{gsub(/bps/,"",$2); print $2}' <<<"$INFO")"
CFG_AUTH="$(awk -F': *' '/Config authority/{print $2}' <<<"$INFO")"
WD_AUTH="$(awk -F': *' '/Withdrawal authority/{print $2}' <<<"$INFO")"
MINT_WITHHELD="$(awk -F': *' '/Withheld fees/{print $2}' <<<"$INFO" | cut -d. -f1)"
RPC="$(solana config get | awk '/RPC URL/{print $3}')"
INDEXER_RPC="${ASHEM_INDEXER_RPC:-$RPC}"
VRAW="$(acct_raw "$VAULT")"

# ---- dynamic trigger buffer -------------------------------------------------
NOW="$(date +%s)"
echo "$NOW,$SUPPLY" >> "$HISTORY"
BUFFER="$(awk -F, -v now="$NOW" -v sup="$SUPPLY" -v days="$BUFFER_DAYS" -v def="$DEFAULT_DAILY_BURN" '
  !reft && $1 >= now-604800 && $1 < now { reft=$1; refs=$2 }
  END { rate=def; if (reft && now-reft>=3600){ r=(refs-sup)/((now-reft)/86400); if(r>0) rate=r } printf "%d", rate*days }' "$HISTORY")"
TRIGGER=$(( FLOOR + BUFFER ))

# ---- derive state from chain ------------------------------------------------
STATE=IDLE
if [[ "$CFG_AUTH" == *"not set"* && "$WD_AUTH" == *"not set"* ]]; then
  STATE=PUBLISH_PROOF; [[ -f "$PROOF" ]] && STATE=DONE
elif [[ "$CUR_FEE" != 0 && "${UP_FEE:-$CUR_FEE}" != 0 ]]; then
  if (( SUPPLY <= TRIGGER )); then
    STATE=SET_FEE_ZERO
  elif [[ -n "$(withheld_sources || true)" || "${MINT_WITHHELD:-0}" -ne 0 || "${VRAW:-0}" -ne 0 || -f "$INFLIGHT" ]]; then
    STATE=HARVEST_SPLIT
  fi
elif [[ "$CUR_FEE" != 0 ]]; then
  STATE=WAIT_SWITCHOVER
else
  if [[ -n "$(withheld_sources || true)" || "${MINT_WITHHELD:-0}" -ne 0 || "${VRAW:-0}" -ne 0 || -f "$INFLIGHT" ]]; then
    STATE=FINAL_HARVEST_SPLIT
  elif [[ "$WD_AUTH" != *"not set"* ]]; then STATE=REVOKE_WITHDRAW
  else STATE=REVOKE_FEE_CONFIG; fi
fi

log "STATE=$STATE supply=$SUPPLY floor=$FLOOR buffer=$BUFFER trigger=$TRIGGER cur_fee=${CUR_FEE}bps up_fee=${UP_FEE:-n/a}bps vault_raw=${VRAW:-0} mint_withheld=${MINT_WITHHELD:-0}"

# ---- one action per run -----------------------------------------------------
case "$STATE" in
  IDLE) ;;
  HARVEST_SPLIT) do_split HARVEST_SPLIT ;;
  SET_FEE_ZERO)
    SIG="$(spl-token set-transfer-fee "$MINT" 0 0 | sig_of)"
    spl-token display "$MINT" | grep -q "Upcoming fee: 0bps" || { log "ERROR: SET_FEE_ZERO not confirmed on-chain"; exit 1; }
    log "SET_FEE_ZERO ok sig=$SIG (activates at epoch switchover)";;
  WAIT_SWITCHOVER)
    log "WAIT_SWITCHOVER current fee still ${CUR_FEE}bps, 0bps pending";;
  FINAL_HARVEST_SPLIT) do_split FINAL_HARVEST_SPLIT ;;
  REVOKE_WITHDRAW)
    SIG="$(spl-token authorize "$MINT" withheld-withdraw --disable | sig_of)"
    spl-token display "$MINT" | grep -q "Withdrawal authority: (not set)" || { log "ERROR: REVOKE_WITHDRAW not confirmed"; exit 1; }
    log "REVOKE_WITHDRAW ok sig=$SIG - withheld-withdraw authority is gone forever";;
  REVOKE_FEE_CONFIG)
    SIG="$(spl-token authorize "$MINT" transfer-fee-config --disable | sig_of)"
    spl-token display "$MINT" | grep -q "Config authority: (not set)" || { log "ERROR: REVOKE_FEE_CONFIG not confirmed"; exit 1; }
    log "REVOKE_FEE_CONFIG ok sig=$SIG - transfer-fee-config authority is gone forever";;
  PUBLISH_PROOF)
    { echo "# \$ASHEM ENDGAME - proof of termination"
      echo; echo "Generated: $(date -u +%FT%TZ)"
      echo; echo "Final supply: $(spl-token supply "$MINT")"
      echo "Dev wallet (received 1/3 of every harvest): $DEV_WALLET"
      if [[ -f "$LEDGER" ]]; then
        echo "Cumulative burned (base units): $(awk -F, '{s+=$3} END{print s+0}' "$LEDGER")"
        echo "Cumulative to dev (base units): $(awk -F, '{s+=$4} END{print s+0}' "$LEDGER")"
      fi
      echo; echo '```'; spl-token display "$MINT"; echo '```'
      echo; echo "## Full action log (every decision, every signature)"
      echo '```'; cat "$LOGF"; echo '```'
    } > "$PROOF"
    log "PUBLISH_PROOF ok wrote $PROOF";;
  DONE) log "DONE nothing to do";;
esac
