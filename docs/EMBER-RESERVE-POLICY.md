# Ember Reserve Policy

The Ember Reserve (`2vPwdFBLHBriu53vZ9c6fKidtMbdmLssKDB6Xpo4TJSW`) held 467,689,828 $ASHEM when this policy was published, ~73% of the supply. That concentration is real, and we are not hiding it. This policy restricts how it can move.

**Purpose.** The Reserve exists only to add locked liquidity to the official $ASHEM/SOL pool (Raydium CPMM `HGbXLfdyadNCT591B3RYPVNBHvv9gVV3Eubg6uZ9WrR6`, Burn & Earn), or to be burned. It is not for sale and not for marketing payments.

**Restriction.** 459,000,000 $ASHEM were placed in a Streamflow vesting contract, released **weekly over 104 weeks**, starting one week after creation: ~4.41M per week, of which ~4.35M arrive after the 1.5% transfer fee. Recipient: Fee-Key (`HWtS6J76iq8SEqF1g6aBEH6U6tRiWviZqdHDFtE7se5F`), the wallet that signs liquidity additions. Nobody can cancel the contract or speed it up. Its recipient is Fee-Key; the Reserve wallet could still allow Fee-Key to redirect future releases. If that ever happens, we will publish it. More $ASHEM can be added to it; nothing can come out ahead of schedule.

**What stays outside the lock.** 814,600 remain in the Reserve wallet, under the same purpose. The declared operational wallet (`Adwbuucngmsh6ASpjk2vQBtnGMkYASCLiDUehAhikTQb`, ~29.55M) is not part of the Reserve.

**Tokens unlock weekly. Liquidity additions depend on matching-asset availability and are reported after execution.**

**Discretionary purchases.** The team may, at its sole discretion, acquire $ASHEM from the official liquidity pool to pair with SOL for liquidity additions. Any tokens acquired for this purpose are added back to the pool and locked via Burn & Earn. There is no set amount, schedule, or commitment to make purchases; they may not occur or may stop at any time.

These are operational team transactions, not organic market demand, and are published after execution with their transaction hash. While not intended to support price or generate trading volume, any swap in a liquidity pool affects price and pool activity metrics, which can include whether data sites index the pool.

**Log:** On 2027-01-01, the operational wallet executed a 0.01 SOL swap to try to get the pool indexed (`6ksoPHc1UzszCoucLF3etz9UZNyb5AUoSpb4N4H5DxUAifezvSeKrRnhUiyHUrNZsUAs9H9mHStcoYXoVN5xfMr`).

**What the contract enforces, and what it doesn't.** The contract enforces the pace: nothing unlocks early, and unclaimed weeks stay in the contract. Once a week is unlocked, Fee-Key can claim it, then or later. Using it only for liquidity or burns is our commitment, and you can check it: every claim will be published with the transactions that used it.

**What this is not.** A reserve lock is not locked liquidity, and it doesn't remove every risk. It makes the largest holder slow, scheduled and public.

**Costs.** Streamflow's fee: 0.21 SOL plus 0.19% in tokens (~872K $ASHEM), charged as each week is claimed. The 1.5% $ASHEM transfer fee applies on the deposit, each release and each pool addition; the public guard harvests it (2/3 burned, 1/3 dev).

**Test first.** Before the real contract, we ran a 10,000 $ASHEM test with the same settings to check the numbers on-chain: contract [`6ugJsbvsVFKYWprQHHi6TusgW5UJ1LzPTvwNXsmKY4aS`](https://solscan.io/account/6ugJsbvsVFKYWprQHHi6TusgW5UJ1LzPTvwNXsmKY4aS). Its tokens go to liquidity like the rest.

**Executed (2026-12-27).**
- Contract: [`6c8C5S5gohRXNkZBpUh9Lzg2UMwFUaihpUKL6xHgSt2b`](https://app.streamflow.finance/contract/solana/mainnet/6c8C5S5gohRXNkZBpUh9Lzg2UMwFUaihpUKL6xHgSt2b) ("Ember Reserve vesting")
- Creation tx: [`5TwXHYQEWycRRHy16mLAN3JwzixdyvjuHQQBWmtWbEmkz9KreC31q7h4ofvkPEuytvyrKoPaQPn8cPiSzDVrg5wQ`](https://solscan.io/tx/5TwXHYQEWycRRHy16mLAN3JwzixdyvjuHQQBWmtWbEmkz9KreC31q7h4ofvkPEuytvyrKoPaQPn8cPiSzDVrg5wQ)
- Escrow: [`B56qrTtyoz9CsJksXN3E7k1z9bvrcjYXFC99BSDnt3s`](https://solscan.io/account/B56qrTtyoz9CsJksXN3E7k1z9bvrcjYXFC99BSDnt3s), 459,872,100 $ASHEM (459M plus Streamflow's token fee)
- Debited from the Reserve: 466,875,228.43 $ASHEM, including the 1.5% transfer fee (7,003,128.43, harvested by the guard) and Streamflow's fee
- Schedule: linear, weekly, 4,413,461.54 $ASHEM per week, from 2026-12-27 17:55 UTC to 2028-12-24 17:55 UTC. First unlock: 2027-01-03 17:55 UTC.

*Published: 2026-12-26. Updated: 2026-12-27 (vesting executed), 2026-12-29 (corrected: an earlier version said nobody can change the recipient), 2027-01-02 (added: discretionary purchases). Changes to this policy are made only by new commits to this file, so its full history is public.*
