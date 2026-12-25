q: can you try to write a crisp spec incl. edge cases

a:

# Football.TXT Nano: Core Specification

Version 1.0 — proposed clarification of the Nano format

This document defines the core syntax and interpretation rules for Nano
Football.TXT. It is intended to make independent lexers and parsers agree.
Examples in the existing samples remain valid unless noted below. Where this
specification resolves behavior that was previously ambiguous, the resolution
is normative for conforming implementations.

## 1. Document and lines

A document is UTF-8 text divided into lines. LF and CRLF line endings are
accepted. A final line ending is optional. Leading and trailing spaces on a
line are ignored; spaces between match fields are required. Tabs are not
separators and should be reported as invalid input.

Each non-comment line is one of:

```text
blank
heading
round header
date header
match
```

Lines are interpreted independently by the lexer. A match never continues
onto the next line.

## 2. Comments and blank lines

A comment line has optional leading spaces followed by `#`. It is ignored and
does not change parser state.

An inline comment starts at `#` when the `#` is preceded by at least one space.
The marker and the rest of the line are ignored. A literal `#` is not supported
inside a field. In particular, status text and venue names cannot contain it.

A blank line clears the active date and kickoff time. It does not clear the
current competition section or round.

## 3. Headings and rounds

A heading starts with one to six `=` characters, followed by a non-empty title.
Optional trailing `=` characters are decorative. For example:

```text
= Premier League 2026/27
== Group A
=== Pool 1 ===
```

The first level-one heading is the document title. A second level-one heading
is an error. A heading clears the active round, date, and time. A level-one
heading also clears all section headings. A level-two through level-six
heading replaces its level and any deeper section headings; skipped levels
are allowed and do not create empty section names.

A round header starts and ends with a matching marker. Supported markers are
`▪`, `─`, `--`, and `::`. The ending marker is optional. A comma-separated
round header contains multiple round labels:

```text
▪ Matchday 1
-- Playoffs, Final --
:: Promotion/Relegation, Leg 1 ::
```

A round header replaces the active round and clears the active date and time.
Blank lines and date headers preserve the active round.

## 4. Dates and times

Dates are accepted in these forms:

```text
YYYY-MM-DD
YYYY-M-D
[weekday ]Mon D[, YYYY]
[weekday ]D Mon [YYYY]
```

Month and weekday names are English names or abbreviations supported by the
reference implementation; matching is case-insensitive. Commas after weekday
names are optional. A weekday is optional but, when supplied, must agree with
the resolved calendar date. A mismatch is an error.

Dates must be valid Gregorian calendar dates. A date header contains only a
date. A match may have a date and/or time before the home team.

Times use 24-hour `H:MM` or `HH:MM` notation, with hours `0`–`23` and minutes
`00`–`59`. Normalize a one-digit hour to two digits when serializing. A time
is valid even when no date is known.

### Year inference

An explicit four-digit year establishes the current year inference anchor.
The first date without a year is an error if no valid explicit-year date has
appeared earlier in the document.

For a yearless date, use the anchor year unless its month and day are earlier
than the most recently resolved date. In that case, infer the next calendar
year. Repeating the same date does not advance the year. This supports a
season that runs across New Year. Yearless dates must otherwise appear in
chronological order; include an explicit year when listing an earlier date
within the same season. Invalid dates do not change the inference anchor.

### Inherited date and time

Parser state starts with no active date or time. The following rules apply in
document order:

| Input line | Active date afterward | Active time afterward | Round |
| --- | --- | --- | --- |
| Blank line | cleared | cleared | unchanged |
| Comment line | unchanged | unchanged | unchanged |
| Heading | cleared | cleared | cleared |
| Round header | cleared | cleared | replaced |
| Date header | set to header date | cleared | unchanged |
| Match with date | set to match date | set to match time, or cleared if absent | unchanged |
| Match without date, with time | unchanged | set to match time | unchanged |
| Match without date or time | unchanged | unchanged | unchanged |

Thus a match inherits the active date and time when the corresponding field is
absent. An explicit date without a time clears an inherited time before that
match. An invalid date or malformed line is rejected and clears the active
date and time so later matches cannot accidentally inherit stale values.

## 5. Match syntax

A match has one home team, a `v`, `vs`, `vs.`, or `-` separator, and one away
team. The separator must be surrounded by spaces. Team names consist of
space-separated words containing Unicode letters, digits, or the characters
`.`, `'`, `&`, `/`, and `-`. Each team must contain at least one Unicode
letter. A team name cannot contain the match separator as a separate word.
Quoted fields and escaping are not part of this version of Nano.

The complete line shape is:

```text
[date] [time] home separator away [score] [venue] [status]
```

The optional fields must appear in this order. Fields are separated by one or
more spaces. A line with no date, time, score, venue, or status is a valid
fixture.

### Scores

Scores contain non-negative integers from 0 to 99. A basic score is an
unqualified reported result:

```text
Arsenal v Chelsea 2-1
```

A full score may include a half-time result, extra-time result, and penalty
shootout:

```text
Arsenal v Chelsea 2-1 (1-0)
Arsenal v Chelsea 2-2 aet (1-1, 0-0)
Arsenal v Chelsea 2-2 aet, 5-4 pen
Arsenal v Chelsea 1-1 (0-0), 3-4 pen
Arsenal v Chelsea 3-4 pen
```

In the `aet` form, the score immediately before `aet` is the extra-time score;
the first score in parentheses is the full-time score and the optional second
is half-time. The score before `pen` is the penalty-shootout score. Without
`aet`, a score before parentheses or `pen` is the full-time score. Accepted
extra-time spellings are `aet`, `a.e.t`, and `a.e.t.`; accepted penalty
spellings are `p`, `p.`, `pen`, `pen.`, and `pens`, case-insensitively.

### Venue and status

A venue starts with `@` followed by at least one space. Commas separate venue
hierarchy components:

```text
Arsenal v Chelsea @ Emirates Stadium, London
```

A status is non-empty free text enclosed in square brackets:

```text
Arsenal v Chelsea 1-0 [abandoned at 64']
```

The closing `]` ends the status. Nested brackets, escaping, and a literal `#`
are not supported. Status vocabulary is not restricted by this syntax.

## 6. Errors and recovery

A conforming lexer reports errors with one-based line and column positions.
Lexing a malformed line is atomic: it produces one line error, not partial
match tokens. A parser rejects that line, reports the error, and continues at
the next line. Invalid dates, weekdays, times, and malformed match lines are
errors; they must not be silently converted into fixtures or dates.

Errors are data returned by the library, not output printed to standard
output. Applications may choose how to display or log them.

## 7. Data model and JSON

Each parsed match contains its teams and the applicable date, time, round,
section path, score, venue, and status when present. A missing value is null
in the in-memory model and omitted from compact JSON.

In compact JSON:

- `title` is the first level-one heading, when present.
- `round` is the comma-and-space-joined round label.
- `date` is an ISO `YYYY-MM-DD` string.
- `time` is included whenever present, even if the match has no date.
- A basic score is a two-element array.
- A full score is an object with any of `ft`, `ht`, `et`, and `p`, each a
  two-element array.
- `ground` is the comma-and-space-joined venue hierarchy.
- `status` is the status text.
- Section headings are retained by the in-memory parser; this compact JSON
  profile does not currently serialize them.

## 8. Compatibility and implementation notes

The existing Ruby reference code is an early implementation and does not yet
enforce every rule above. In particular, weekday validation, year rollover,
some error-recovery rules, and serialization of a time without a date need
implementation work. It also accepts empty status brackets and strips inline
comments at any `#`, whereas this specification requires non-empty status
text and a space before an inline comment marker. Existing files should be
checked for conformance before relying on those clarified behaviors.

Quoted team names, literal delimiters within names, stable match identifiers,
and richer machine-readable status vocabularies are intentionally outside
this core specification. They can be considered as separately versioned
extensions.
