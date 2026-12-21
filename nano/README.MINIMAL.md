
q: if you can start from zero / scratch.  can you design a minimal / tiny structured football text format for schedules & results (easy to read & write for humans but also parseable)?

a:

I’d start with a **pipe-delimited match record**: explicit fields, one match per line, and no hidden date/time inheritance. It’s a little more repetitive than prose, but much easier to parse consistently.

```text
@title Premier League 2026/27
@round Matchday 1

2026-08-15 | 13:30 | Everton | Aston Villa | 1-2 | Goodison Park
2026-08-15 | 16:00 | Arsenal | Chelsea | - | Emirates Stadium
2026-08-16 | -     | Liverpool | Man City | - | Anfield
```

**Core rules:** Every match has six fields, in order: date, time, home team, away team, score, venue. Fields are separated by `|`; surrounding spaces are ignored. Dates use `YYYY-MM-DD`; times use 24-hour `HH:MM`. Use `-` for unknown or absent values—so an unplayed match has `-` as its score. Team and venue names are plain text and cannot contain `|` or a line break. `@title` and `@round` are optional labels that apply to following matches; a new round replaces the previous one. Lines starting with `#` are comments; inline comments aren’t supported.

For example, this is a complete record with no round or venue:

```text
2026-08-15 | - | Arsenal | Chelsea | - | -
```

I’d keep the first version deliberately small: one reported score such as `2-1`, without trying to encode half-time, extra time, or penalties. Those can be added later with a defined syntax once the basic format proves useful. The main tradeoff is deliberate: repetition makes each match independently understandable and avoids subtle state bugs.


---


q: can you try a more literal style  (ideally reading like a newspaper or football yearbook)?


a:  Yes—use the visual grammar of a newspaper results column: **dates as datelines, fixtures as prose, and results between the teams**.

```text
Premier League 2026/27

Matchday 1

Saturday, 15 August 2026
13:30  Everton v Aston Villa @ Goodison Park
16:00  Everton 1-2 Aston Villa @ Goodison Park
16:00  Arsenal 2-1 Chelsea @ Emirates Stadium

Sunday, 16 August 2026
18:30  Liverpool v Man City @ Anfield
```

The parser can distinguish a fixture from a result by the separator: `v` means no score; an exact score token like `1-2` between team names means a result. `@` introduces an optional venue, and a time at the beginning is optional. A result line without a time remains readable:

```text
Everton 1-2 Aston Villa
```

To keep it parseable, I’d make the first nonblank line the title, use standalone date lines as datelines, and treat other standalone lines as section headings such as rounds or stages. A date applies to following matches until another date or section heading; blank lines don’t change it. Times never carry over. Comments use full lines beginning with `#`; no inline comments or quoting in the core format.

That keeps the page feeling like a yearbook while giving parsers clear signals. I’d leave half-time, extra-time, and penalty notation for a later extension rather than cluttering the basic results line.


---

q: any ideas on marking up  headings  or   round lines?

a:  I’d use **`=` for competition headings** and **`▪` for round labels**. They’re easy to spot, unambiguous beside match lines, and already familiar from Nano Football.TXT:

```text
= Premier League 2026/27
▪ Matchday 1

Saturday, 15 August 2026
13:30  Everton v Aston Villa

▪ Matchday 2
Saturday, 22 August 2026
...
```

If you want nested headings, repeat `=` to show the level: `= Competition`, `== Group A`, `=== Section`. Keep `▪` specifically for a round or matchday, rather than using heading levels for both concepts.

For typing without Unicode, `-- Matchday 1 --` is a reasonable ASCII alias. I’d document one canonical marker and one optional alias, rather than accumulating lots of styles.


---


q: any idea on handling round hierarchy  possibly with (different) markers?

a: Use a **small set of distinct markers, one per hierarchy level**. For example:

```text
= Champions League

▪ Group Stage
▫ Group A
◦ Matchday 1
2026-09-15
20:00  Team A v Team B

▫ Group B
◦ Matchday 1
...
▪ Knockout Stage
▫ Quarter-finals
◦ First Leg
...
```

Define the markers as levels, not fixed meanings: level 1 is the broad stage, level 2 its subdivision, and level 3 the round or leg. A new marker replaces that level and clears any deeper levels; date lines and matches inherit the current hierarchy. That makes the same structure work for groups, playoffs, and cup rounds.

For ASCII-only editing, use a consistent alias set such as `*`, `**`, and `***` at the start of otherwise standalone lines. I’d avoid encoding hierarchy with indentation alone—it’s easy to lose when files are copied or reformatted.


---

q: any idea or recommendation to keep groups separate from rounds? any ideas on syntax or markers?


a: Keep **group** and **round** as separate fields, not just different levels of one hierarchy. A group identifies which set of teams a match belongs to; a round says when it happens in the competition.

For readable markers, I’d use `○` for a group and `▪` for a round:

```text
= Champions League
◇ Group Stage

○ Group A
▪ Matchday 1
2026-09-15
20:00  Team A v Team B

▪ Matchday 2
2026-09-22
20:00  Team A v Team C

○ Group B
▪ Matchday 1
2026-09-15
20:00  Team D v Team E
```

Define each marker independently: a new group replaces the current group and clears the round; a new round replaces only the round. Matches inherit both. That way “Matchday 1” can appear under multiple groups without becoming ambiguous in the parsed data. For maximum portability, spell them out as `Group: A` and `Round: Matchday 1`; the markers can be a visual shorthand.


---

q: any ideas on markers or syntax for quoted names for teams, venues, rounds etc?

a:  Use **ASCII double quotes** for names that contain syntax characters; leave ordinary names unquoted for readability. Quotes make punctuation literal, so a team name can contain `v`, and a venue name can contain commas:

```text
○ Group: "Group A"
▪ Round: "Quarter-final, 1st Leg"

2026-04-01
20:00  "Racing v Union" v "The Town" @ "Stadium, East", London
```

A small, predictable rule set: inside quotes, `\"` means a literal quote and `\\` means a literal backslash; line breaks aren’t allowed.

Outside quotes, `v` separates teams, `@` starts the venue, commas separate venue components, and the leading markers identify group and round lines.

I’d avoid requiring quotes around every name: selective quoting stays yearbook-friendly, while the parser can treat quoted text as one exact name. For maximum clarity, use explicit labels such as `Group:` and `Round:` after their markers rather than relying on marker shapes alone.


---

q: any other ideas or comments?

a:  A few principles will keep the format readable **and** prevent parser disagreements:

- Make structure visible, but keep the markers few: one for competition headings, one for groups, one for rounds.
- Define inheritance precisely—or repeat dates when that makes a fixture easier to understand on its own. Don’t let blank lines change state implicitly.
- Keep match records one line each, with a clear distinction between fixtures and results.
- Treat quoted names as exact text; don’t make punctuation inside quotes carry structure.
- Start with a tiny normative spec and a shared set of valid/invalid examples before adding more features.

I’d defer IDs, arbitrary metadata, and elaborate score details until real use cases call for them. The best test for the design is whether a person can scan a season’s fixtures naturally while two independent parsers produce the same matches.


---

q: can you comment or propose inheritance precisely  and  how to deal with blank lines for reseting dates or times?

a:

I’d make blank lines **purely visual**—they should never reset context. Otherwise adding or removing whitespace can silently change match dates.

A simple rule set:

- A standalone date line sets the **active date** for following matches, across blank and comment lines, until another date line or a section marker.
- A date written on a match applies **only to that match**; it does not change the active date.
- A time belongs to its match only. **Never inherit times**—omitting one means kickoff time is unknown.
- A competition, group, or round marker clears the active date; write a date after the marker if needed.
- An undated match is valid and has no date. A malformed line doesn’t change the active date.

```text
▪ Matchday 1
2026-08-15

13:30  Everton v Aston Villa
16:00  Arsenal v Chelsea

2026-08-16
        Liverpool v Man City
```

Both Saturday matches inherit August 15 despite the blank line; Liverpool inherits August 16, with no inherited kickoff time. This gives concise schedules without making whitespace meaningful.


---

q:  how about using a hruler e.g.  -  or -- for reseting the state for date & time  or using the empty set char? any other ideas or comments (on date & time inheritance)?

a: A standalone `---` is a good **explicit date reset**: it’s easy to type, visible in a yearbook-style file, and unambiguous when reserved as a line by itself. I’d make ordinary blank lines purely visual and define `---` to clear the active date only; group and round remain unchanged.

```text
▪ Matchday 1
2026-08-15
13:30  Everton v Aston Villa

---

13:30  Arsenal v Chelsea
```

The Arsenal fixture has no date. I wouldn’t use `∅` for this: it’s less familiar, harder to type, and suggests a value inside a field rather than a section boundary. If you like its explicitness, `Date: -` could be an alternative reset line, but avoid supporting both.

For simpler inheritance, **never inherit kickoff times**—a missing time always means unknown. A date header applies to following matches until another date, `---`, or a group/round/competition heading. An inline date on a match should apply only to that match and leave the active date unchanged. This keeps local exceptions from unexpectedly shifting the rest of the schedule.

---

q:   any ideas on how to reset the round header to nothing?

a:

▪ Round: Matchday 1
2026-08-15
13:30  Team A v Team B

▪ Round: -
13:30  Team C v Team D



<!--

▪ ---
---

-->


a: Use a standalone `---` where you want the active date cleared. In this example, it would go after the last November 11 fixture:

```text
=England FA Challenge Cup 1871/72=

▪ 1st Round
Nov 11
  Barnes              2-0  Civil Service
  Crystal Palace      0-0  Hitchin            [Both Qualified]
  Maidenhead          2-0  Great Marlow
  Upton Park          0-3  Clapham Rovers
---
  Royal Engineers     w/o  Reigate Priory
  Wanderers           w/o  Harrow Chequers

```

Define `---` on its own line to clear the date only; it leaves the round in effect. Blank lines then remain purely for layout.

---


<!--
Nov 11
  Barnes              2-0  Civil Service
  Crystal Palace      0-0  Hitchin            [Both Qualified]
  Maidenhead          2-0  Great Marlow
  Upton Park          0-3  Clapham Rovers

Royal Engineers     w/o  Reigate Priory
Wanderers           w/o  Harrow Chequer


Nov 11

  Barnes              2-0  Civil Service
  Crystal Palace      0-0  Hitchin            [Both Qualified]
  Maidenhead          2-0  Great Marlow
  Upton Park          0-3  Clapham Rovers

---

  Royal Engineers     w/o  Reigate Priory
  Wanderers           w/o  Harrow Chequer



Nov 11
  Barnes              2-0  Civil Service
  Crystal Palace      0-0  Hitchin            [Both Qualified]
  Maidenhead          2-0  Great Marlow
  Upton Park          0-3  Clapham Rovers
-∅-
  Royal Engineers     w/o  Reigate Priory
  Wanderers           w/o  Harrow Chequer


 --- or -∅-  ## reset date
 -▪-         ## reset round & date

 or  -;-   or  -/-  or -!- ?
 or  -?-   or  -x-

-->