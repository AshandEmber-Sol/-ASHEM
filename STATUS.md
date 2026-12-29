# $ASHEM: current status

**Last updated:** 2026-12-29

**$ASHEM is live on Solana mainnet.** The token was deployed on 2026-07-26, the burn mechanism has been running since
2026-08-10, and trading opened on 2026-09-07.

## Milestones

| Date | Milestone | Proof |
|---|---|---|
| 2026-07-26 | Token deployed on mainnet; mint, freeze and metadata authorities revoked | [Deployment log](docs/MAINNET-DEPLOY-LOG.md), [mint transaction](https://solscan.io/tx/593jR1aN3mgzdGYKhWEcFnX7vohtbr812X7eYz127vtJU3ifduS8nuEgk34cESZfMJnQ3VcYFwkT41t9M3Lmm5Bv) |
| 2026-08-10 | Automated harvest and burn connected to the mainnet token | [Workflow](.github/workflows/endgame-mainnet.yml), [run reports](state/mainnet/endgame-health.md) |
| 2026-09-07 | ASHEM/SOL pool opened on Raydium, launch liquidity locked permanently (Burn & Earn) | [Pool](https://www.geckoterminal.com/solana/pools/HGbXLfdyadNCT591B3RYPVNBHvv9gVV3Eubg6uZ9WrR6), [lock transaction](https://solscan.io/tx/5LYxKkPTbjUoSoGZN8jueXgDe3NARvFUciQ5YmFuibrUihrWQ1Z724U8EcsSAx6TQeEPY9J6kozwMzp1vBTXu5hf) |
| 2026-12-27 | 459,000,000 $ASHEM from the Ember Reserve placed in a non-cancelable vesting contract | [Ember Reserve Policy](docs/EMBER-RESERVE-POLICY.md) |

## Token

| Parameter | Value |
|---|---|
| Network | Solana mainnet-beta |
| Mint | [`BGRvzRVpdPvzHQXPax5MqERsxZLprvWVTvUzpUUUhXot`](https://solscan.io/token/BGRvzRVpdPvzHQXPax5MqERsxZLprvWVTvUzpUUUhXot) |
| Program | Token-2022 (`TokenzQdBNbLqP5VEhdkAS6EPFLC1PHnBqCXEpPxuEb`) |
| Initial supply | 1,000,000,000 |
| Current supply | Falls with each burn: see [supply history](state/mainnet/supply-history.csv) or read the mint |
| Supply floor | 300,000,000 |
| Transfer fee | Always exactly 1.5%, no per-transaction cap |
| Mint and freeze authority | Revoked |

## What to know

- **Two authorities are still active, by design:** transfer-fee config and withdraw-withheld. Both sit on
  `DBj2zRbarj6J1DAnMmb47Wb1saEgLWPK8VFAuZCZFpmJ`. The script needs them to harvest fees, and it revokes both
  at the end of the process.
- **The burn is a public, verifiable process, not a protocol guarantee.** Token-2022 withholds the fee; the script burns
  it. The withdraw authority could technically redirect withheld fees, and any such move would be visible on-chain.
- **The final phase has not happened yet.** Turning the fee off, the last burn and both revocations run when supply
  gets close to 300,000,000. That sequence was tested on a local validator, not yet on mainnet.

## Devnet

Devnet is used only for the practice demo at https://ashem.xyz/demo, which has its own test token. It is separate from
the $ASHEM token above.

The pre-launch technical report of July 2026, with the original test results, remains in the
[git history](https://github.com/AshandEmber-Sol/-ASHEM/blob/2d6931312724a44189aee6486c298eaaf7ed5cd6/STATUS.md).
