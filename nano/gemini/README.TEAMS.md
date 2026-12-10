In Football.TXT and similar structured sports formats, team qualifiers serve several distinct purposes: disambiguating clubs from different countries in international tournaments (Real Madrid (ESP)), marking tournament progression ((W) for winner, (Q) for qualified), or noting seeded/reserve/youth squads (Barcelona B, Germany U21).
Because parentheses (...) are already heavily used in Football.TXT for goal scorers, half-time scores, and penalty shootouts, overloading them further with team qualifiers creates parsing headaches.
Here are the main design variants for team qualifiers, ordered from most compatible with existing text to cleanest for a deterministic lexer.

1. Curly Braces {...} (Recommended for Unambiguous Lexing)

Since square brackets [...] are used for dates/stage breakdowns and parentheses (...) are used for goals/shootouts, curly braces {...} are completely unused in Football.TXT.
• Syntax: Bayern München {GER}   2-1   Arsenal {ENG}
• Progression / Status: Spain {GER, W}   2-1   England {ENG} or Ajax {NED, Q}
• Lexer Benefit: Zero ambiguity. Whenever the lexer sees {, it immediately knows it is reading team metadata, regardless of whether it appears before a score, after a score, or inside a standings table.

2. Pipe / Slash Suffixes (| or /)

Borrowing from tabular and pipe-delimited formats, attaching qualifiers directly to the team token with a non-alphanumeric symbol keeps the team and its metadata bound together as a single visual unit.
• Syntax: Red Bull Salzburg | AUT   1-3   Brest | FRA
• Multiple Qualifiers: Inter Milan | ITA, C (Champion) or PSV | NED, Q
• Lexer Benefit: Because team names never contain |, your text-run regex simply stops at | and emits a :TEAM_QUALIFIER token immediately after :TEAM.

3. Sigil Prefixes (@ or # or ^)

Instead of wrapping qualifiers in brackets, using a prefix symbol attached to uppercase codes works well for lightweight inline tags.
• Syntax: Celtic @SCO   5-1   Slovan Bratislava @SVK
• Status Tags: Bayer Leverkusen @GER ^C (Champion) or Liverpool ^Q (Qualified)
• Lexer Benefit: Very fast to scan with simple word-boundary rules (@[A-Z]{3} for country/association codes and \^[A-Z]+ for status flags) without needing matching open/close delimiters.

4. Structured Parentheses (Closest to Standard Football.TXT)

If you prefer keeping standard parentheses for human readability, you can avoid collisions with goal lines and scores by enforcing strict placement and content rules:
• Rule 1 (Single-space binding): A qualifier must be attached to the team name with one space (Arsenal (ENG)), whereas goal blocks are separated by two or more spaces or sit on a new line.
• Rule 2 (Uppercase-only codes): Restrict qualifiers to uppercase letters and digits ((ENG), (U21), (W), (H)). Because player names in goal blocks use mixed case ((Kane 12')) and scores use hyphens ((1-0)), the lexer can distinguish them reliably.

Comparison of Variants


Variant	Example	Lexer Complexity	Visual Readability
Curly Braces	Club Brugge {BEL}	Very Low (dedicated delimiter)	High (clear separation)
Pipe Suffix	Club Brugge | BEL	Low (single character split)	Medium (slightly technical)
Sigil Prefix	Club Brugge @BEL ^Q	Low (stateless regex match)	Medium (compact, Twitter-like)
Strict Parentheses	Club Brugge (BEL)	Medium (relies on case & spacing)	Very High (standard prose style)


Handling Squad Types vs. Match Qualifiers

When designing your AST (Abstract Syntax Tree), it helps to separate intrinsic squad identifiers from temporary match/tournament qualifiers:
• Keep squad designations inside the team name: Identifiers like U21, II, B, or Women (e.g., Borussia Dortmund II or Spain U21) are part of the team's actual identity. Let your lexer consume them as part of the :TEXT / :TEAM token so Borussia Dortmund and Borussia Dortmund II resolve to distinct database records.
• Emit tournament/country tags as separate tokens: Country codes (GER), group placeholders (1A, W37), and status flags (Q, W, C) are contextual metadata. Emitting them as a :QUALIFIER token lets your parser attach them to the match entry without altering the canonical team lookup name.
If you'd like to integrate one of these into your Ruby setup, let me know:
• Which qualifier style (curly braces, pipes, sigils, or strict parentheses) fits your taste best
• Whether you need to support tournament placeholders (like Winner Match 1 or 1A vs 2B in knockout brackets)
I can update the Ruby lexer rules and show how the parser attaches them to team records.
