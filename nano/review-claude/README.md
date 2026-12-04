

I use EBNF-ish notation:
- `[ ]` means optional,
- `{ }` means zero or more, and
- `|` separates alternatives. Literals are in quotes.



## 1. Lexical grammar (`lexer.rb`)

### Preprocessing (before anything else)

```
- strip a leading BOM; replace invalid UTF-8 bytes with U+FFFD
- split into physical lines; each line is lexed on its own
- per line: NBSP -> space; trailing whitespace removed (leading kept, for columns)
- columns are 1-based character offsets; a tab counts as 1
```

### Classifying a line

```
WS = " " | TAB

line = comment-line                         -> no token
     | blank                                -> BLANK
     | heading                              -> H1 .. H6
     | round-header                         -> ROUND_HEADER
     | date-header                          -> DATE_HEADER
     | match-line                           -> DATE? TIME? TEAM VS TEAM SCORE? GEO? STATUS? END
     | (anything that fails above)          -> ERROR  (replaces ALL tokens of that line)
```

The line type is decided by the first non-blank character and then by whether the rest matches.

```
first non-WS char is "="       -> must be a heading, else error
first non-WS char is "▪"       -> must be a round header, else error
whole line is a date           -> date-header
otherwise                      -> match-line
```

### Comments and blanks

```
comment-line   = WS* "#" { any }                       (always, whatever follows the #)
inline comment = WS+ "#" ( WS | "#" | end-of-line ) { any }   (stripped before classifying)
blank          = WS*        (after comment stripping; so "   # x" is a comment, "   " is blank)
```

So `Group #1` is not a comment (no space after `#`), but `... 2-1  # note` and `... ## note` are.

### Heading and round header

```
heading       = WS* "="{1,6} WS* HTEXT WS* [ "="+ WS* ]        -> H<n>, n = number of leading "="
HTEXT         = char-not-"="-or-WS { char-not-"=" }             (so "=Foo=" and "== Foo ==" both work)

round-header  = WS* "▪" WS* RTEXT WS* [ "▪"+ WS* ]
RTEXT         = { char-not-":|▪" } char-not-":|▪-or-WS"         (":" and "|" are reserved)
```

### Date and time

```
DATE         = YYYY "-" M{1,2} "-" D{1,2}        followed by WS or end-of-line
TIME         = H{1,2} ":" MM                      followed by WS or end-of-line;  hour <= 23, minute <= 59
date-header  = WS* DATE WS*
```

The lexer does not check that a date exists, so `2025-13-45` lexes fine. The parser checks it.

### Match line

```
match-line = WS* [ DATE WS* ] [ TIME WS* ]
             HOME  WS+ "v" WS+  AWAY
             [ WS* SCORE ]  [ WS* GEO ]  [ WS* STATUS ]  WS*  end-of-line
```

Anything left over before the end of the line is an error ("unexpected ...").

```
WORD   = ( letter | combining-mark | digit | "." | "'" | "’" | "&" | "/" | "(" | ")" | "-" )+
HOME   = WORD { WS+ WORD }     -- a WORD that is exactly "v" cannot continue the name
AWAY   = WORD { WS+ WORD }     -- a WORD cannot start a score, i.e. ["("] N "-" N (not followed by a digit)
```

Team names must contain at least one letter, and runs of whitespace inside a name collapse to one space.

### Score

```
PAIR  = N ( "-" | "–" ) N          N = 1-3 digits, not followed by another digit
AET   = "aet" | "a.e.t" [ "." ]    case-insensitive, not followed by a letter
PEN   = "pens" | "pen" [ "." ] | "p" [ "." ]    case-insensitive, not followed by a letter
pen-tail = WS* "," WS* PAIR WS* PEN

SCORE = PAIR WS* AET [ WS* "(" WS* PAIR [ WS* "," WS* PAIR ] WS* ")" ] [ pen-tail ]
          -> { et: PAIR1, ft: PAIR2, ht: PAIR3 }   (ft, ht optional)    "2-2 aet (1-1, 0-0)"
      | PAIR WS* PEN
          -> { p: PAIR }                                                "3-4 pen"
      | PAIR [ WS* "(" WS* PAIR WS* ")" ] [ pen-tail ]
          -> { ft: PAIR1, ht: PAIR2 }                                   "2-1 (1-0)", "1-1, 3-4 pen"
```

A trailing `pen-tail` adds `p`. In the second alternative, nothing more can follow. The alternatives are tried in this order: `aet` first, then pen-only, then plain.

### Geo and status

```
GEO    = "@" WS+ NAME { WS* "," WS* NAME }       NAME = WORD { WS+ WORD }
         -> list of names, e.g. ["Camp Nou", "Barcelona"]
STATUS = "[" { char-not-"]" } "]"                 -> trimmed text; must not be empty
```

The order is fixed: `SCORE`, then `GEO`, then `STATUS`.

## 2. Token grammar (`parser.rb`)

```
document   = { statement }
statement  = BLANK
           | ERROR                                   (already reported by the lexer; skipped)
           | heading | round | date-header | match

heading     = H1 | H2 | H3 | H4 | H5 | H6
round       = ROUND_HEADER
date-header = DATE_HEADER
match       = [ DATE ] [ TIME ] TEAM VS TEAM [ SCORE ] [ GEO ] [ STATUS ] END
```

The parser groups tokens by line number first. A line without a closing `END` is skipped, and the parser only reports it if the lexer did not. Any token in the wrong place gives "unexpected X in match line", and a missing `TEAM VS TEAM` gives "malformed match line".

## 3. Context rules (semantics, not syntax)

```
headings : stack by level. A new Hn drops all deeper headings, then sets level n.
           (H3 without H1/H2 is fine: the missing levels are just left out)
round    : set by ROUND_HEADER. Cleared by any heading.
date     : set by DATE_HEADER or by an inline DATE on a match line (carries forward to the
           following matches). Cleared by any heading or round header.
           An invalid date (e.g. 2024-02-31): header -> date becomes nil + error;
           inline -> that match is skipped + error.
time     : never inherited.
```

## 4. Resulting match

```
Match(line, headings[], round, date, time "HH:MM", team1, team2,
      score: Score(ft, ht, et, p)  -- each nil or [home, away];
             aet? = et present, pen? = p present, result = et || ft,
      geo[], status)
```

Two details are my own choices, not part of any spec: the order `SCORE`, `GEO`, `STATUS`, and the "reset" rules in section 3. If your real files turn out to follow different rules, each of those is a small, local change.