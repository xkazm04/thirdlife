# WP-04-01 (night of 5 Dec 2026, lane sound): the feedback ledger (TLFeel). The example fires one call of every channel
# at a fixed frame; its bot compares the rows with a literal list (so every run gives the same rows) and reads
# answers / first_answer / count. Invariants repeats idle and bot runs: the ledger is never state.
ledger_pack="$EX/ex_feel_ledger"
check feel.ledger_lint 0 lint "--pack=$ledger_pack" -- '"id":"lint.fence","ok":true' '"bypasses":\[\]'
check feel.ledger_bot 0 bot "--pack=$ledger_pack" --frames=90 -- '"id":"bot.ok","ok":true' '"id":"bot.completed","ok":true' '"row_count":14' '"failed":\[\]'
check feel.ledger_invariants 0 invariants "--pack=$ledger_pack" --frames=90 --bot-frames=90 -- '"id":"invariants.bot_deterministic","ok":true'
