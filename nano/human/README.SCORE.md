## Score format

Scores use hyphens between the home and away values:

```text
HOME v AWAY  SCORE
```

### Basic score

```text
2-1
```

A basic score is an unqualified match result. The format does not determine whether it represents full time, extra time, or an unresolved result.

A score component contains one or two digits.

### Full time and half time

Use parentheses for the half-time score:

```text
2-1 (1-0)
```

- `2-1` — full-time score
- `(1-0)` — half-time score

### After extra time

Use `aet` for a score after extra time:

```text
2-2 aet
```

FT and HT values may optionally follow in parentheses:

```text
2-2 aet (1-1)       # extra-time and full-time scores
2-2 aet (1-1, 0-0)  # extra-time, full-time, and half-time scores
```

The accepted extra-time spellings are `aet`, `a.e.t`, and `a.e.t.`.

### Penalty shoot-out

Add the penalty score after a comma and use `pen`:

```text
1-1, 4-3 pen
```

FT and HT may also precede the penalty score:

```text
1-1 (0-0), 4-3 pen
```

A penalty score may appear without FT or ET:

```text
4-3 pen
```

The accepted penalty spellings are `p`, `p.`, `pen`, `pen.`, and `pens`.

### Complete examples

```text
2-1
1-1 (0-0)
2-2 aet
2-2 aet (1-1)
2-2 aet (1-1, 0-0)
2-2 aet, 5-4 pen
2-2 aet (1-1, 0-0), 5-4 pen
1-1, 3-4 pen
1-1 (0-0), 3-4 pen
4-3 pen
```

The canonical forms are `aet` for extra time and `pen` for penalties. Alternative spellings are accepted for compatibility.