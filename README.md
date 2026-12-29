# Ash & Ember ($ASHEM)

> **Status: live on Solana mainnet since 2026-07-26.** This repository runs the production token.

| | |
|---|---|
| Network | Solana **mainnet-beta** |
| Mint | [`BGRvzRVpdPvzHQXPax5MqERsxZLprvWVTvUzpUUUhXot`](https://solscan.io/token/BGRvzRVpdPvzHQXPax5MqERsxZLprvWVTvUzpUUUhXot) |
| Deployed | 2026-07-26 ([deployment log](docs/MAINNET-DEPLOY-LOG.md), with every transaction) |
| Trading pool | Raydium CPMM, ASHEM/SOL, open since 2026-09-07: [`HGbXLfdyadNCT591B3RYPVNBHvv9gVV3Eubg6uZ9WrR6`](https://www.geckoterminal.com/solana/pools/HGbXLfdyadNCT591B3RYPVNBHvv9gVV3Eubg6uZ9WrR6) |
| Harvest and burn | Running on mainnet every 6 hours since 2026-08-10 ([workflow](.github/workflows/endgame-mainnet.yml), [ledger](state/mainnet/harvest-ledger.csv)) |
| Current status page | [STATUS.md](STATUS.md) |

The [`ashem-demo`](https://github.com/AshandEmber-Sol/ashem-demo) repository holds the website (https://ashem.xyz),
which includes a practice demo on Solana devnet. The demo uses separate test tokens; it is not the $ASHEM token.

Solana memecoin built on the Token-2022 program (spl-token-2022), using only native extensions — no Anchor, no custom contracts.

Initial supply 1,000,000,000 | Decimals 9 | TransferFeeConfig extension (always exactly 1.5%, no per-transaction cap) | Circulating floor 300,000,000.

Transparency: the Transfer Fee extension does NOT burn tokens by itself — it only withholds a percentage on each transfer. The actual burn is an explicit step executed by a script (fee harvest, burn, and automatic fee shutoff once the 300M floor is reached).

The commands, scripts, and GitHub Action that operate the token are all in this repository.

## Official links

- Website: https://ashem.xyz
- X: https://x.com/ashembersol
- Discord: https://discord.gg/x2EXHsztxp
- Reddit: https://www.reddit.com/r/AshAndEmber/
- GitHub: https://github.com/AshandEmber-Sol
- Mint: [`BGRvzRVpdPvzHQXPax5MqERsxZLprvWVTvUzpUUUhXot`](https://solscan.io/token/BGRvzRVpdPvzHQXPax5MqERsxZLprvWVTvUzpUUUhXot)

Anything not on this list is not us.

## Automated endgame (scripts/endgame.sh)

A single public script runs the entire lifecycle of the burn mechanism,
including its own termination. It runs on a cron (GitHub Actions). Each run reads
the REAL on-chain state, derives a state, and executes at most ONE action:

IDLE -> HARVEST_SPLIT -> SET_FEE_ZERO -> WAIT_SWITCHOVER -> FINAL_HARVEST_SPLIT -> REVOKE_WITHDRAW -> REVOKE_FEE_CONFIG -> PUBLISH_PROOF -> DONE

- Dynamic buffer trigger: fee->0 is scheduled at supply <= 300M + (7-day average daily burn x 5 days), because the epoch switchover (~2-4.5 days on mainnet) leaves the burn still running. Documented fallback: DEFAULT_DAILY_BURN in the script while there's no history yet.
- Idempotent: state is NEVER persisted locally; each run derives it from the mint. A run interrupted at any point resumes without duplicating burns or skipping revocations (tested: T4).
- Revocation of both keys is already written in the code: the REVOKE_WITHDRAW and REVOKE_FEE_CONFIG steps in scripts/endgame.sh.

### Local validator test results (32-slot epochs)

- T1: a scheduled fee change DOES execute even if the transfer-fee-config authority is revoked during the switchover. Revocation only blocks new changes.
- T2: harvest + burn reduces supply by exactly the withheld amount.
- T3: full E2E sequence through DONE with both authorities set to None.
- T4: interruption mid-FINAL_HARVEST_BURN -> the next run recovers from on-chain state (covers the vault-has-balance-but-no-withheld branch).
- T5: with a simulated burn rate of 8M/day, the trigger fired at 300M+40M and the final supply stayed >= 300M.

### Key custody (decision)

GitHub Actions secret (option a). Reasons: the workflow is auditable line by line (consistent with "readability as a feature"); the key's blast radius is bounded and public (it can't mint, can't freeze, can't touch LP; worst case = redirect withheld fees or schedule a fee change visible on-chain ~2 epochs before it takes effect); and the key has a scheduled expiration in REVOKE_WITHDRAW/REVOKE_FEE_CONFIG. A separate signing environment (option b) protects the key more but breaks the readability for external auditors, which is the project's core asset.

### Automation (GitHub Actions)

The script runs in two separate workflows, each every 6 hours:

| Workflow | Network | Public state |
|---|---|---|
| [`endgame-mainnet.yml`](.github/workflows/endgame-mainnet.yml) | **Mainnet**, the real token | [`state/mainnet/`](state/mainnet) |
| [`endgame.yml`](.github/workflows/endgame.yml) | Devnet, the website's practice demo | `state/` |

- The mainnet workflow has been configured and running since 2026-08-10. Its settings live in the repository's `mainnet`
  environment: public variables `ASHEM_MINT`, `ASHEM_VAULT` and `ASHEM_DEV_WALLET`, and secrets `ASHEM_AUTHORITY_KEYPAIR`
  (see "Key custody"), `ASHEM_RPC_URL` and `ASHEM_INDEXER_RPC`.
- The demo cannot trigger the mainnet workflow.
- Every run commits its state directory (supply history + decision/signature log) back to the repo: the full audit trail lives in git history.
- Solana CLI pinned to the version tested locally (v4.0.2).

### Fee split (1.0% burn / 0.5% dev)

The transfer fee stays **1.5% total** for whoever transfers — always exactly 1.5%, with no per-transaction cap. On harvest, the collected fees are SPLIT:

- **2/3 -> burn** (lowers supply toward the 300M floor)
- **1/3 -> dev wallet** (project sustainability, fully transparent on-chain flow)

Rounding rule (quotable): `dev_cut = floor(total/3)`, the remainder goes to `burn_cut`. **Rounding ALWAYS favors the burn, never the dev.**

The dev wallet is a **destination, not an authority**: it signs nothing, has no power over the mint, only receives. No new key was introduced by the split (it uses the existing withdraw-withheld authority). The transfer to the dev pays the 1.5% like any holder (Token-2022 doesn't exempt accounts); the burn is fee-free, so supply drops by exactly `burn_cut`. Once the endgame is reached (0% fee + keys revoked), the flow to the dev dies along with the burn.

Every mainnet harvest is logged in [`state/mainnet/harvest-ledger.csv`](state/mainnet/harvest-ledger.csv) (`ts,total,burn_cut,dev_cut,burn_sig,dev_sig`), so anyone can add up how much has been burned vs. how much has gone to the dev, without trusting anyone.

State machine states: `IDLE -> HARVEST_SPLIT -> SET_FEE_ZERO -> WAIT_SWITCHOVER -> FINAL_HARVEST_SPLIT -> REVOKE_WITHDRAW -> REVOKE_FEE_CONFIG -> PUBLISH_PROOF -> DONE`.

**RPC requirement:** the harvest step uses `getProgramAccounts` to enumerate accounts with withheld fees. Public RPCs (devnet and mainnet) block that query against the Token-2022 program, so an indexer RPC (e.g., Helius) is required in the `ASHEM_INDEXER_RPC` variable (secret). All other operations use the normal RPC (`ASHEM_RPC_URL`).

**CRITICAL — the vault wallet:** `ASHEM_VAULT` must be a DEDICATED token account, empty at the start, used ONLY to collect fees. It must NEVER be the treasury or any account with a real balance: harvest+split sweeps the vault's entire balance. As a safeguard, the script aborts without moving anything if a single harvest would move more than 10% of supply (likely misconfiguration).

## Treasury allocation and the Ember Reserve

After the 2026-09-07 launch, the treasury's undistributed supply was split into three parts, all verifiable on-chain:

- **Burned upfront:** 350,000,000 $ASHEM, irreversible.
- **Ember Reserve:** 500,000,000 $ASHEM allocated (492,500,000 received after the 1.5% transfer fee) to
  `2vPwdFBLHBriu53vZ9c6fKidtMbdmLssKDB6Xpo4TJSW`. Its only purpose is to add locked liquidity
  (Burn & Earn) or to be burned.
- **Operational wallet:** ~30,000,000 $ASHEM (`Adwbuucngmsh6ASpjk2vQBtnGMkYASCLiDUehAhikTQb`).

On 2026-12-27, 459,000,000 $ASHEM from the Reserve were placed in a non-cancelable
[Streamflow vesting contract](https://app.streamflow.finance/contract/solana/mainnet/6c8C5S5gohRXNkZBpUh9Lzg2UMwFUaihpUKL6xHgSt2b),
released weekly over 104 weeks. Tokens unlock weekly; liquidity additions depend on matching-asset
availability and are reported after execution.

**[Ember Reserve Policy](docs/EMBER-RESERVE-POLICY.md)** is the document of record: what the contract
enforces, what it doesn't, and every address involved.

The original plan was a monthly burn prepared with `scripts/bucket-b-prep.sh`. Weekly liquidity additions
replaced it in September 2026, and the script is not part of the current process. It stays in the
repository for reference; it signs nothing and holds no keys.