q:  can you suggest your ideal (alternate) score format if you can start / design from scratch?

a: If I could redesign it from scratch, I'd make every number say what it is and let the order carry the timeline. Today's format has two kinds of ambiguity:

- **Parentheses change meaning.** `(1-0)` is half-time unless `aet` appears before it, in which case it's full-time, and `(1-1, 0-0)` swaps the order again.
- **The headline score is the odd one out.** In `2-2 aet (1-1, 0-0)` the biggest number comes first, but it's the latest stage, and the earlier stages are tucked away in parentheses.

## Proposal: a comma-separated list of tagged scores

```
score = stage { "," stage }
stage = PAIR [ TAG ]
PAIR  = N "-" N                 (en dash accepted, normalized to "-")
TAG   = "ht" | "ft" | "aet" | "pen"
```

| Old | New |
|---|---|
| `2-1` | `2-1` (unchanged, a bare pair means `ft`) |
| `2-1 (1-0)` | `1-0 ht, 2-1 ft` (or `2-1, 1-0 ht`) |
| `2-2 aet` | `2-2 aet` (unchanged) |
| `2-2 aet (1-1, 0-0), 5-4 pen` | `0-0 ht, 1-1 ft, 2-2 aet, 5-4 pen` |
| `1-1, 3-4 pen` | `1-1 ft, 3-4 pen` (or `1-1, 3-4 pen`) |
| `3-4 pen` | `3-4 pen` (unchanged) |

Rules:

1. **A bare pair is `ft`**, so the 95% case stays as short as it is today. A bare pair is allowed at most once.
2. **Each tag appears at most once**, and all stages are optional. Order doesn't matter to the parser, but the canonical form is chronological: ht, ft, aet, pen. A formatter or linter can enforce that.
3. **`aet` is the cumulative score after extra time**, as in a match report. `pen` is the shoot-out tally only and is never added to the goals.
4. **There's no "final score" field.** Derive it instead: the result is `aet`, else `ft`, and the winner is `pen` if present, else the higher result.

## Why I'd pick this

- **No positional meaning.** Nothing depends on what came before it, so the `scan_score` method collapses from a three-way branch into a short loop: scan a pair, optionally scan a tag, repeat while a comma follows.
- **It reads like an announcer's timeline.** `0-0 ht, 1-1 ft, 2-2 aet, 5-4 pen` needs no spec.
- **The redundancy buys validation.** Because every stage is explicit, the lexer or parser can warn on impossible data:
  - `ht` must not exceed `ft` on either side.
  - `ft` must not exceed `aet`.
  - `aet` requires a drawn `ft`, and `pen` requires a drawn previous stage.

  The current format can't check any of that, because there's nothing to cross-check.
- **Stage names match field names.** The data model becomes `{ht:, ft:, aet:, pen:}` instead of today's `et`/`p`.
- **It's backward compatible if you want a transition.** `2-1 (1-0)` still starts with a pair followed by `(`, which can't be confused with the new form. You could accept both and have a formatter rewrite old files.

## Alternatives I considered

- **Key-value:** `ft=1-1 aet=2-2 pen=5-4`. Equally unambiguous, but noisier to type and read for a format meant to be hand-written.
- **Score between the teams:** `Arsenal 2-1 Chelsea`. This is familiar, and it removes the lexer's lookahead hack, which stops the away team before something that looks like a score. But the stage list doesn't fit between the teams, so you'd need a second block anyway. I'd keep `v` for fixtures and put the score after the teams. The cost is the rule "a team-name word can't look like `N-N`", which costs nothing in practice.
- **Keeping `[awarded]` or `[postponed]` as a separate status** rather than a score stage. A result like `3-0` that was awarded still has a score, so status and score should stay independent.




q:  any idea on how to deal with unknown scores / plain results e.g. x-x that might be ft or aet or awarded or something else?