The Football.TXT scoreline format is designed for human readability, which creates a few subtle ambiguities for a lexer and parser. Breaking down its trade-offs makes it easier to design an ideal alternative.

Critique of the Current Football.TXT Score Format

In standard Football.TXT, scores look like 2-1, 1-1 (0-0), 2-1 a.e.t. (1-1, 0-0), or 4-3 pen. (1-1, 1-1, 0-0).
• Strengths (Compact & Familiar): It mirrors how sports newspapers and European match tickers print scores. A human reader can immediately see the final result, half-time score, and extra-time progression on a single line.
• Weakness 1 (Reverse Chronological Order): The headline score comes first (2-1), followed by the end-of-90-minutes score (1-1), and finally the half-time score (0-0). For a parser, extracting the timeline of the match requires reading the parenthetical numbers backward.
• Weakness 2 (Overloaded Parentheses): Parentheses are used for half-time scores (0-0), goal scorer lists (Wirtz 89'), and team qualifiers (GER). If a match line puts the goal scorers right next to a scoreline without clear spacing, the lexer has to look inside the parentheses to tell (1-0) apart from (Kane 12').
• Weakness 3 (Penalty Shootout Ambiguity): Writing 4-3 pen. (1-1) is clear, but some datasets write 1-1 (4-3 pen.) or 5-4 pso. Supporting every variation forces complex regex lookaheads in the lexer.

My Ideal Scoreline Format

If designing a structured text format from scratch to maximize both human readability and unambiguous parsing, the ideal format separates progressive match stages using clean delimiters and avoids reusing parentheses.

1. The Ideal Syntax Structure

Use a chronological bracketed progression or explicit stage tags after the final score:
• Standard 90-Minute Match:
Arsenal   2-1   Chelsea   [HT 1-0]
• Extra Time Match:
Spain   2-1 aet   Germany   [HT 0-0, FT 1-1]
• Penalty Shootout Match:
Argentina   3-3 (4-2 pen)   France   [HT 2-0, FT 2-2, AET 3-3]
• Unplayed / Scheduled Fixture:
Liverpool   vs   Real Madrid
• Awarded / Postponed Match:
Team A   3-0 awd   Team B or
Team A   ppd   Team B

2. Why This Format Works Better

• Reserves (...) Strictly for Shootouts and Goal Scorers: By placing half-time and regulation breakdowns inside [HT ..., FT ...] square brackets, parentheses are freed up exclusively for penalty shootouts (4-2 pen) and the goal scorer block on the next line.
• Explicit Stage Labels (HT, FT, AET): Labeling each sub-score eliminates guesswork. In a match that goes to penalties, [HT 2-0, FT 2-2, AET 3-3] tells the parser the exact cumulative score at every whistle in chronological order.
• Consistent Modifiers Without Periods: Dropping periods from a.e.t. and pen. (using aet, pen, awd, ppd, abd) prevents dot-characters from colliding with abbreviations in team names (like 1. FC Köln or St. Pauli).
• Clean Lexer Grammar: A single deterministic token rule handles every possible match outcome without backtracking:
ruby
# Matches: 2-1, 2-1 aet, 3-3 (4-2 pen), 3-0 awd, vs, ppd
SCORE_REGEX = /
  \b(?:vs|ppd|abd|canc)\b
  |
  \b\d+-\d+
  (?:\s+\(\d+-\d+\s+pen\))?
  (?:\s+(?:aet|awd))?
  \b
/x
Use code with caution.

Summary Comparison


Feature	Standard Football.TXT	Ideal Format

90-Min + Half-Time	2-1 (1-0)	2-1 [HT 1-0]
Extra Time	2-1 a.e.t. (1-1, 0-0)	2-1 aet [HT 0-0, FT 1-1]
Penalties	4-3 pen. (1-1, 1-1, 0-0)	1-1 (4-3 pen) [HT 0-0, FT 1-1]
Parentheses Role	HT scores, goals, & notes	Penalty shootout & goals only
Lexer Complexity	High (requires lookaheads)	Low (single flat regex)

Would you like to update the Ruby lexer to support this cleaner scoreline syntax, or are you aiming to stay 100% compatible with existing OpenFootball datasets?
