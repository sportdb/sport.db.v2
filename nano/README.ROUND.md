# check alternate round markers / chars

- use  ::  - why? why not?
- or use -- / ──
  - why? why not?


- use different squares for different levels ??
   - e.g.  ▫ (White Small Square) or ▪ (Black Small Square)
   - or  nested square (▣)  ???


use > for starting  notes  e.g.

```
  > Qualified: 1. Mexico (7 pts), 2. Canada (5 pts)
```




```
▣  Group A       or (inline)   ▣A  ▣B  ▣1    ???
▪ Matchday 1
▫ Leg 1       or  ▪▪ Leg 1

or (all-in-one)
▪ Matchday 1, Leg 1

```


```
-  use for level "0"  - like parts (in books)
      or use reserved marker for group ???
▣  Regular Season
▣  Playoff        or  ?? or |- or |--  or |: or |:: Playoff     ???
▪   Finals        or   -- Finals
▫   Leg 1         or   --- Leg 1
```



```
▪ Matchday 1
:: Matchday 1
-- Matchday 1
── Matchday 1

▪ Matchday 1 ▪
:: Matchday 1 ::
-- Matchday 1 --
── Matchday 1 ──

▪▪ Leg 1
::: Leg 1
--- Leg 1
─── Leg 1



(inline) short cut version ??
▪1
▪QF
altenatives:
::1    ??   or :1:  ??
::QF   ??   or :QF: ??

-1-    ??  or --1    ??
─1─
-QF-   ??  or --QF   ??
─QF─

add for header unicode alternative - why? why not?

═ (double horizontal)
═ English Premier League 2026/27 ═    vs
= English Premier League 2026/27 =      // not much differance really

══ Group A ══
== Group A ==

```

---

If a human is typing these manually, I would use the single-line prefix (├─ Matchday 1 or ── Matchday 1) or stick to standard ASCII (-- Matchday 1 --) because multi-line boxes and continuous horizontal lines require tedious counting of characters and constant copy-pasting.
When typing by hand, you want a marker that is one line tall and doesn't require you to line up a right-hand border or match exact widths across different rounds (like Matchday 1 vs. Matchday 12).

Best Box-Drawing Options for Manual Typing


1. The Left-Margin Anchor (Zero width-matching required)

You just paste ├─  at the start of the round. You don't even need the vertical │ bars underneath if you want to save keystrokes—just indent the matches with two spaces.
text
├─ Matchday 1
  Arsenal vs Chelsea
  Liverpool vs Man City

├─ Matchday 12
  Chelsea vs Liverpool
Use code with caution.

2. The Short Prefix Rule (Fixed length, easy to copy-paste)

Instead of extending the line all the way to the right, just use two or three horizontal characters before the title. It takes zero effort to keep consistent across single-digit and double-digit matchdays.
text
── Matchday 1
Arsenal vs Chelsea
Liverpool vs Man City

── Matchday 12
Chelsea vs Liverpool
Use code with caution.
(Or use heavy lines ━━ Matchday 1 or double lines ══ Matchday 1 for the exact same low-effort workflow.)

3. The Corner Flag (Clean & Asymmetric)

Uses just two characters (┌─) to create a subtle "top-left corner" effect that frames the header without forcing you to close the box.
text
┌─ Matchday 1
  Arsenal vs Chelsea
  Liverpool vs Man City

┌─ Matchday 12
  Chelsea vs Liverpool
Use code with caution.

Quick Typing Tip for Humans

Since ─, ├, and ┌ aren't directly on a standard keyboard, typing them manually every time gets annoying fast. Two easy workarounds:
• Keep a 3-line template at the top of your .txt file with your favorite markers (├─ , ── , ┌─ ) so you can quickly copy-paste them as you type.
• Use OS text replacement (like AutoHotkey on Windows, Text Replacement on Mac, or Espanso) so typing something like ;md automatically expands into ├─ Matchday .
If you tell me what operating system or text editor you use (e.g., Windows Notepad, Mac TextEdit, VS Code, Obsidian), I can give you the fastest keyboard shortcut or auto-expand trick for inserting these characters while typing.


  ---


Unicode box-drawing characters (the U+2500 block) are special symbols designed specifically for plain-text layouts, aligning seamlessly without gaps in any fixed-width (monospace) font like Consolas, Menlo, or Courier.
I would use light horizontal lines (─) or rounded corners (╭─) for a clean, modern look that doesn't overwhelm the match text underneath.

Box-Drawing Character Building Blocks

• Light lines: ─ (horizontal), │ (vertical), ┌ ┐ └ ┘ (sharp corners), ├ (T-junction)
• Heavy lines: ━ (thick horizontal), ┃ (thick vertical), ┏ ┓ ┗ ┛ (thick corners)
• Double lines: ═ (double horizontal), ║ (double vertical), ╔ ╗ ╚ ╝ (double corners)
• Rounded corners: ╭ ╮ ╰ ╯ (softens the boxy look)

Plain-Text Header Styles for Football Fixtures


1. The Left-Border Tree (Compact & Connected)

Uses a vertical line to visually group all the matches belonging to that round together.
text
├─ Matchday 1
│  Arsenal vs Chelsea
│  Liverpool vs Man City
│
├─ Matchday 2
│  Chelsea vs Liverpool
Use code with caution.

2. The Rounded Tab (Modern & Soft)

Creates a clean, self-contained label without looking overly rigid.
Show Code
Download diagram SVG

3. The Heavy Banner (High Contrast)

Great for major tournament stages (like Quarter-finals or Finals) or breaking up a massive season file.
text
━━ Matchday 1 ━━━━━━━━━━━━━━━━━━
Arsenal vs Chelsea
Liverpool vs Man City
Use code with caution.

4. The Double-Line Broadcast Header (Classic Scoreboard Feel)

Mimics old-school teletext or newspaper sports sections.
text
══ Matchday 1 ══════════════════
Arsenal vs Chelsea
Liverpool vs Man City
Use code with caution.

5. The Open Bracket (Minimalist Frame)

Gives the structure of a box without closing off the right side, making it very easy to type or generate via script.
Show Code
Download diagram SVG

6. The Centered Rule (Editorial)

Balances the round title cleanly in the middle of a divider line.
text
────────── Matchday 1 ──────────
Arsenal vs Chelsea
Liverpool vs Man City


---

For plain .txt files containing football fixtures, I would use » Matchday 1 or [ Matchday 1 ] because they rely on standard keyboard characters that render reliably in every text editor and monospace font without alignment issues.
While emojis like ⚽ fit the theme, they can sometimes disrupt spacing in monospace .txt files or fail to render in older text viewers.
Here is how the best .txt-safe options look in a typical football fixture list:

1. The Double-Angle (Sleek & Dynamic)

Great if you want something compact that mimics the small footprint of your original ▪ marker.
text
» Matchday 1
  Arsenal vs Chelsea
  Liverpool vs Man City

» Matchday 2
  Chelsea vs Liverpool
Use code with caution.

2. The Bracketed Header (High Scannability)

Best if your .txt file is long and you want your eyes to snap immediately to the start of each round.
text
[ Matchday 1 ]
  Arsenal vs Chelsea
  Liverpool vs Man City

[ Matchday 2 ]
  Chelsea vs Liverpool
Use code with caution.

3. The Underlined Header (Classic & Clean)

Uses simple hyphens to create a clear visual break between rounds, which looks great in fixed-width fonts (like Notepad, VS Code, or terminal viewers).
text
Matchday 1
----------
Arsenal vs Chelsea
Liverpool vs Man City

Matchday 2
----------
Chelsea vs Liverpool
Use code with caution.

4. The Box-Drawing Line (Broadcast Style)

Uses standard Unicode box-drawing characters (─), which align smoothly in .txt files without looking messy.
text
── Matchday 1 ──────────────
Arsenal vs Chelsea
Liverpool vs Man City

── Matchday 2 ──────────────
Chelsea vs Liverpool

Use code with caution.


---

For a multi-level football schedule typed manually in plain text, I would pair ■ (Black Square) for the Competition/Stage and ▫ (White Small Square) or ▪ (Black Small Square) for the Matchday, as changing the size and fill creates an immediate visual hierarchy without requiring extra keystrokes or alignment.
Here are four cohesive combinations designed specifically for manual typing in .txt files:

1. The Size & Fill Contrast (Cleanest & Most Natural)

Uses a large, bold square for the main league or tournament, stepping down to a small hollow square for each round, and simple indentation (or a hyphen) for the matches.
text
■ PREMIER LEAGUE 2026/27

  ▫ Matchday 1
    Arsenal vs Chelsea
    Liverpool vs Man City

  ▫ Matchday 2
    Chelsea vs Liverpool
Use code with caution.

2. The "Goal Net" & Solid Pair (Football-Themed)

Uses the crosshatched square (▦) for the top-level competition and the medium solid square (◼) for the rounds.
text
▦ CHAMPIONS LEAGUE — LEAGUE PHASE

  ◼ Matchday 1
    Real Madrid vs Bayern Munich
    Inter Milan vs PSG

  ◼ Matchday 2
    Bayern Munich vs Inter Milan
Use code with caution.

3. The Vertical Bar & Square Combo (Modern Scoreboard)

Uses a thick rectangular block (▌) to anchor the main section like a sidebar accent, with a nested square (▣) for the matchdays.
text
▌ BUNDESLIGA

  ▣ Matchday 1
    Dortmund vs Leverkusen
    RB Leipzig vs Stuttgart

  ▣ Matchday 2
    Leverkusen vs RB Leipzig
Use code with caution.

4. Four-Level Hierarchy (For Complex Tournaments)

If your files include sub-stages (like Group Stage vs. Knockout Rounds, or specific dates under each matchday), you can stack four distinct geometric weights:
text
■ WORLD CUP 2026
  ▦ Group A
    ▪ Matchday 1
      ▫ USA vs Mexico
      ▫ Canada vs Costa Rica
Use code with caution.

Quick Template Tip for Manual Typing

Keep a 3-line legend at the very top of your .txt file so you can quickly copy-paste the symbols as you build out the schedule:
text
TEMPLATE: ■ League | ▫ Matchday | ▦ Stage
Use code with caution.
If you also include dates, kick-off times, or match results/scorers on the fixture lines, let me know what details you track—I can show you a clean plain-text layout for the match lines themselves so the whole file stays readable.


---


For a multi-level football schedule typed manually in plain text, I would pair ■ (Black Square) for the Competition/Stage and ▫ (White Small Square) or ▪ (Black Small Square) for the Matchday, as changing the size and fill creates an immediate visual hierarchy without requiring extra keystrokes or alignment.
Here are four cohesive combinations designed specifically for manual typing in .txt files:

1. The Size & Fill Contrast (Cleanest & Most Natural)

Uses a large, bold square for the main league or tournament, stepping down to a small hollow square for each round, and simple indentation (or a hyphen) for the matches.
text
■ PREMIER LEAGUE 2026/27

  ▫ Matchday 1
    Arsenal vs Chelsea
    Liverpool vs Man City

  ▫ Matchday 2
    Chelsea vs Liverpool
Use code with caution.

2. The "Goal Net" & Solid Pair (Football-Themed)

Uses the crosshatched square (▦) for the top-level competition and the medium solid square (◼) for the rounds.
text
▦ CHAMPIONS LEAGUE — LEAGUE PHASE

  ◼ Matchday 1
    Real Madrid vs Bayern Munich
    Inter Milan vs PSG

  ◼ Matchday 2
    Bayern Munich vs Inter Milan
Use code with caution.

3. The Vertical Bar & Square Combo (Modern Scoreboard)

Uses a thick rectangular block (▌) to anchor the main section like a sidebar accent, with a nested square (▣) for the matchdays.
text
▌ BUNDESLIGA

  ▣ Matchday 1
    Dortmund vs Leverkusen
    RB Leipzig vs Stuttgart

  ▣ Matchday 2
    Leverkusen vs RB Leipzig
Use code with caution.

4. Four-Level Hierarchy (For Complex Tournaments)

If your files include sub-stages (like Group Stage vs. Knockout Rounds, or specific dates under each matchday), you can stack four distinct geometric weights:
text
■ WORLD CUP 2026
  ▦ Group A
    ▪ Matchday 1
      ▫ USA vs Mexico
      ▫ Canada vs Costa Rica
Use code with caution.

Quick Template Tip for Manual Typing

Keep a 3-line legend at the very top of your .txt file so you can quickly copy-paste the symbols as you build out the schedule:
text
TEMPLATE: ■ League | ▫ Matchday | ▦ Stage
Use code with caution.
If you also include dates, kick-off times, or match results/scorers on the fixture lines, let me know what details you track—I can show you a clean plain-text layout for the match lines themselves so the whole file stays readable.


---

For tracking all of those details manually in plain text, I would put the date on its own sub-line (or at the start of the match line) and place venues and scorers on an indented second line so individual lines stay short, readable, and easy to type without counting spaces.
Trying to cram the date, kick-off time, teams, score, venue, and scorers onto a single line creates messy horizontal scrolling and forces you to realign columns every time a team name or score changes.
Here are two clean, human-friendly layouts using the square hierarchy:

Option 1: The Stacked Match Block (Easiest to Read & Type)

Each match gets a main line for the core result/fixture and a lightly indented sub-line for the stadium and goalscorers. It takes zero column alignment.
text
■ PREMIER LEAGUE 2026/27

  ▫ Matchday 1

    Sat 15 Aug | 16:00 | Arsenal 2 - 1 Chelsea
      @ Emirates Stadium
      * Saka 14', Havertz 78' | Palmer 52'

    Sun 16 Aug | 18:30 | Liverpool 0 - 0 Man City
      @ Anfield

  ▫ Matchday 2

    Sat 22 Aug | 16:00 | Chelsea vs Liverpool
      @ Stamford Bridge
Use code with caution.
Why this works well manually:
• Before the match: You just type Team A vs Team B and @ Venue.
• After the match: You simply replace vs with 2 - 1 and add the * scorer line underneath—nothing else shifts out of place.
• Scannability: The | pipes separate the date, time, and matchup cleanly, while @ and * act as instant visual cues for venue and goals.

Option 2: Grouped by Date (Less Repetitive Typing)

If multiple matches happen on the same day, pulling the date up one level saves you from typing Sat 15 Aug over and over.
text
■ PREMIER LEAGUE 2026/27

  ▫ Matchday 1
    ▪ Sat 15 Aug
      13:30  Everton 1 - 2 Aston Villa (Goodison Park)
             Goals: Calvert-Lewin 31' | Watkins 44', 82'

      16:00  Arsenal 2 - 1 Chelsea (Emirates Stadium)
             Goals: Saka 14', Havertz 78' | Palmer 52'

    ▪ Sun 16 Aug
      18:30  Liverpool vs Man City (Anfield)
Use code with caution.

Quick Copy-Paste Header for Your .txt File

You can keep this blank skeleton at the top of your document so adding a new round takes seconds:
text
  ▫ Matchday X
    Day DD Mon | HH:MM | Home vs Away
      @ Stadium
      * Scorer 00' | Scorer 00'
Use code with caution.
If you track any extra match events (like red cards, missed penalties, penalty shootouts, or attendance figures), let me know and I can suggest clean plain-text symbols so they blend right into the match block.
