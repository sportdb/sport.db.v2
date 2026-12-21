
# more format ideas / exploration


```
2026-12-19 | Austrian Bundesliga - Matchday 18
    17:00  [NS]  SK Rapid Wien         vs  Red Bull Salzburg
    17:00  [NS]  SK Sturm Graz         vs  LASK

2026-12-12 | Austrian Bundesliga - Matchday 17
    17:00  [FT]  Red Bull Salzburg    2 - 1  SK Sturm Graz      ; 45' Gloukh, 78' Konaté | 62' Kiteishvili
    17:00  [FT]  LASK                 0 - 0  SK Rapid Wien
```

- [ ] after date or match header
      only allow time  (but not date)?


```
2026-12-19 ▪ Austrian Bundesliga - Matchday 18
    17:00    SK Rapid Wien         vs  Red Bull Salzburg
    17:00    SK Sturm Graz         vs  LASK

2026-12-12 ▪ Austrian Bundesliga - Matchday 17
    17:00    Red Bull Salzburg    2-1  SK Sturm Graz      ; 45' Gloukh, 78' Konaté | 62' Kiteishvili
    17:00    LASK                 0-0  SK Rapid Wien

-or-
= Austrian Bundesliga
▪ Matchday 18 ▪  2026-12-19
    17:00    SK Rapid Wien         vs  Red Bull Salzburg
    17:00    SK Sturm Graz         vs  LASK

▪ Matchday 17▪ 2026-12-12
    17:00    Red Bull Salzburg    2-1  SK Sturm Graz      ; 45' Gloukh, 78' Konaté | 62' Kiteishvili
    17:00    LASK                 0-0  SK Rapid Wien


-or-

## inherit inline round too?

2026-12-19
  ▪ Austrian Bundesliga - Matchday 17
    17:00    SK Rapid Wien         vs  Red Bull Salzburg
    17:00    SK Sturm Graz         vs  LASK

2026-12-12
  ▪ Austrian Bundesliga - Matchday 18
    17:00    Red Bull Salzburg    2-1  SK Sturm Graz  ; 45' Gloukh, 78' Konaté | 62' Kiteishvili
    17:00    LASK                 0-0  SK Rapid Wien
```




---


github copilot review of the nano football.txt format:

Yes. I’d keep Nano’s main strength—fixtures that are easy to scan and edit—and make small, explicit extensions rather than turning it into a general data language.

- **Make dates predictable.** Define year inheritance and season rollover precisely, or require ISO dates where exact dates matter. Weekday labels should be either validated or treated as display-only.

- **Specify escaping for awkward names.** Team names containing ` v `, and venues containing commas, `#`, or brackets, are hard to represent unambiguously. A quoted form with documented escaping would solve that without changing ordinary lines.

- **Clarify comments and annotations.** State exactly when `#` starts a comment, and whether status text is free-form or has a known vocabulary. Keep arbitrary notes possible, but distinguish them from machine-readable statuses.

- **Offer optional stable match IDs.** Useful when fixtures are updated or exchanged between tools; avoid making IDs mandatory for hand-written schedules.

- **Publish conformance examples and edge cases.** Especially for blank lines, inherited date/time, multiple headings, date formats, and score variants. This can prevent different implementations from interpreting the same file differently.

I’d preserve existing files as-is and introduce any syntax changes as optional additions. The biggest improvement may be a crisp spec for today’s edge cases before adding more notation.