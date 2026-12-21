## lexer & parser


## discuss

- [ ]  keep BLANK lines as dummies (do NOT change/reset date/time state) - why? why not?
     -   add a hruler `---` (for reseting date/time state)?

- [ ]  add quoted name  e.g. "Yahoo!" or <Yahoo!>
       - reserve "" for (classic) double quoting - why? why not?




## misc. notes

- maybe require TWO SPACES for inline comments before `#` - why? why not?
    fit the "TWO SPACE" breaking rule

- auto-convert tabs (with warning) to TWO SPACES

- maybe add hruler (e.g. - or - - -  or  --- or such)
   that resets inheritance state incl. round (date/time)
    allow mixture of  - o -  or ooo  such - why? why not?
     check syntax/rule for  hruler in markdown

- add magic line comments e.g.

```
#  timezone:  Europe/Paris     -- default timezone
#  aet: false                  -- no extra time
```

- for headings and headers only allow  one or two space indent max!!
-   reserve four spaces and more indent  for match line
     starting possible with ▪   -- why? why not?
     or add a  "inherit" char (dash - ??)   e.g.   - ▪
     or dummy (whitespace) char      e.g.   | ▪    or  ???


---

Protecting Stateful Context After Errors

Because your format carries state (current_date and current_time) down across lines:

 Broken Date Header: If a user types 2026-13-45 (invalid month/day) at column 0,
  emit an INVALID_DATE error, reset current_date = INVALID and current_time = None,
  and suppress "missing date" errors on the indented lines directly beneath
  it so you don't spam 10 cascading errors for one bad header.



## Lexer for the Nano Football.TXT format

```
# spec: https://openfootball.github.io/spec/nano/
#
# Line oriented. The first characters of a line decide what kind of line it is:
#   #            comment - at line start or after whitespace; stripped up front
#   = / == / === heading
#   ▪            round
#   YYYY-MM-DD   stand-alone date (only if nothing else follows)
#   otherwise    match line:  date? time? home " v " away score?  geo? status?
#
# Token types:
#   :HEADING  [level, text]  e.g. H1,H2, etc.
#   :ROUND_HEADER  text
#   :DATE_HEADER  date
#
#   match line tokens:
#   :DATE  "2025-08-15"
#   :TIME     "20:00"
#   :TEAM   name
#   :VS
#   :SCORE
#   :SCORE_FULL    Score struct - the *whole* score (ET, FT, HT, PEN)
#   :STATUS   text
#   :GEO  ["Camp Nou", "Barcelona"]
#   :END
```

##  Parser for the Nano Football.TXT format

```
# Consumes the token stream of NanoLexer and returns an array of Match structs.
#
#   matches, errors = NanoParser.parse_text(txt)
#
# or, if you already have tokens:
#
#   parser  = NanoParser.new(tokens, lexer_errors: lexer.errors)
#   matches = parser.parse
#   parser.errors
#
# The parser only relies on tokens responding to #type, #value, #line (duck typing),
# so it does not need to require the lexer (only parse_text does).
#
# Context rules (what a match inherits from the lines above it):
#   - headings   H1..H6 form a stack; a new Hn drops all deeper headings
#   - round      the last ROUND_HEADER (reset by any heading or round header change)
#   - date       the last DATE_HEADER, or the last inline DATE on a match line
#                (an inline date carries forward to following matches)
#                reset by any heading or round header
#   - time       NEVER inherited - only what is on the match line itself
#
# Grammar (one line = one statement; the lexer emits :END after each match line):
#
#   match :=  DATE? TIME? TEAM VS TEAM (SCORE | SCORE_FULL)? GEO? STATUS? END
```
