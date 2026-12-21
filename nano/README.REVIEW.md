
q:   can you critique the lexer & parser in ruby?

a:
I reviewed the Ruby reference lexer and parser. Overall, they’re readable and sensibly split into tokenization, parsing, and models; the lexer’s line-level errors and support for score variants are particularly clear. The main issues I’d address are:

- **A valid kickoff time can disappear from JSON.** The format permits time without a date, and the parser retains it, but `Match#as_json` only emits `time` inside `if date` (`nano/lib/parser/models.rb:56`). Emit the time independently.

- **An invalid inline date can leave stale state.** `parse_match` returns when `_build_date` fails without clearing the previously inherited date/time (`nano/lib/parser/parser.rb:151`). A later fixture can then inherit the wrong date. Clear inherited state before processing an explicit date; also update `@last_year` only after validating the date (`:227`).


- **Weekday annotations are parsed but ignored.** The lexer records `wday` for dates like `Fri Aug 21`, but the parser doesn’t check it (`nano/lib/parser/parser.rb:227`). A typo can silently assign a contradictory date.

- **Year inference doesn’t handle a season crossing New Year.** Dates without a year always inherit the last explicit year. For schedules spanning December into January, that can produce incorrect dates or errors (`nano/lib/parser/parser.rb:227`). The sample’s season format makes this worth addressing.

- **Library operations print to stdout.** Successful date parsing prints a debug message, and parser errors are pretty-printed as well (`nano/lib/parser/parser.rb:256,278`). That makes the parser noisy to embed or use in pipelines; return diagnostics without printing them.

- **Parser error recovery can stall if token structure is malformed.** In `parse_match`, both malformed-team and unexpected-token branches return without consuming the remaining line tokens (`nano/lib/parser/parser.rb:160,171`). The current lexer generally guarantees the expected token sequence, so this is mostly a robustness hazard—but recovery should discard through `END` or another safe boundary.

- **JSON support modifies core Ruby classes.** `nano/lib/parser/core.rb` adds `as_json` to `Object`, `Array`, and `Hash`. That can conflict with other libraries; local serialization helpers or explicit model methods would avoid global side effects.

I’d prioritize the stale-date bug and the dropped time first, then remove the printing and harden parser recovery.