
For multi-legged playoffs and finals, I would keep the same ▫ subheader for each leg (or tie) and add an explicit AGG: (Aggregate) summary line after the final whistle of the second leg, while using ▌ or ▦ to visually separate the knockout/playoff phase from the regular season.
Two-legged ties introduce three tricky details for manual text files: tracking which leg is which, showing the combined aggregate score, and handling extra time (a.e.t.) or penalties (pen.).
Here are the cleanest ways to handle them without breaking your layout:

1. Grouped by Leg (Best if legs happen on different matchdays)

Treat 1st Leg and 2nd Leg just like Matchdays. On the second leg, add an AGG: line right under the score to show who advances or wins promotion/relegation.

```
▦ PROMOTION / RELEGATION PLAYOFF

  ▫ 1st Leg
    Thu 21 May | 20:30 | SV Ried 1 - 1 Hartberg
      @ Josko Arena
      * Bajic 34' | Avdijaj 61'

  ▫ 2nd Leg
    Sun 24 May | 17:00 | Hartberg 2 - 1 SV Ried (a.e.t.)
      @ Profertil Arena Hartberg
      * Mijic 45', Havel 108' | Pomer 12'
      > AGG: Hartberg 3 - 2 SV Ried (Hartberg stay up)
```

2. Grouped by Tie / Matchup (Best if you have multiple playoff pairings)

If you are tracking 4 or 8 teams in a promotion playoff bracket, grouping both legs under the specific pairing makes it much easier to follow who went through.

```
▦ CHAMPIONSHIP PROMOTION PLAYOFFS

  ▫ Semi-Final A: Leeds United vs Norwich City
    1st Leg | Sun 12 May | 13:00 | Norwich 0 - 0 Leeds (@ Carrow Road)
    2nd Leg | Thu 16 May | 21:00 | Leeds 4 - 0 Norwich (@ Elland Road)
      * Gruev 7', Piroe 20', Rutter 40', Summerville 68'
      > AGG: Leeds United 4 - 0 Norwich City

  ▫ Final (Single Match)
    Sun 26 May | 16:00 | Leeds United 0 - 1 Southampton
      @ Wembley Stadium
      * Armstrong 24'
      > Southampton promoted
```

3. Handling Extra Time & Penalty Shootouts

When a second leg or single-match final goes beyond 90 minutes, keep the 120-minute score on the main line and add the shootout result right next to it in parentheses:

```
  ▫ Final
    Sat 30 May | 21:00 | Team A 1 - 1 Team B (a.e.t., 4-3 pen.)
      @ Neutral Stadium
      * Player A 55' | Player B 88'
      > Team A win on penalties
```

Useful Shorthand Tags for Knockout/Playoff Lines

• > AGG: Team A X - Y Team B — The > arrow makes the final outcome pop visually at the bottom of a tie.
• (a.e.t.) — After extra time.
• (4-3 pen.) — Penalty shootout score.
• (a) — Away goals rule (if tracking historical seasons or competitions that still use it).
If you also maintain league standings tables or a season summary block (champions, promoted/relegated teams, European spots) at the bottom of your .txt files, let me know and I can share a clean, low-effort plain-text format for those too.


---


For a tournament like the World Cup, I would group the fixtures by Group first (▦ Group A), and then use your ▫ Matchday 1 subheaders inside each group, because you almost always want to see a group's full story and head-to-head results together rather than hunting across multiple matchday lists.
However, there is a second common way people type World Cup files—chronologically by Matchday—so here is how both work with your square hierarchy so you can pick the one that fits how you read your notes.

Option 1: Grouped by Group (Best for Following Standings & Qualification)

This keeps all 6 matches of a group in one self-contained block. You can even drop a mini qualification summary (>) at the bottom of the group once Matchday 3 finishes.

```
■ WORLD CUP 2026

  ▦ GROUP A

    ▫ Matchday 1
      Thu 11 Jun | 21:00 | Mexico 2 - 1 South Korea
        @ Estadio Azteca, Mexico City
        * Gimenez 22', Alvarez 68' | Son 41'

      Fri 12 Jun | 00:00 | Canada 1 - 1 Poland
        @ BMO Field, Toronto
        * David 55' | Lewandowski 79'

    ▫ Matchday 2
      Wed 17 Jun | 18:00 | Mexico vs Canada
        @ Estadio Akron, Guadalajara

    ▫ Matchday 3
      Tue 23 Jun | 21:00 | Poland vs Mexico
        @ Estadio Azteca, Mexico City

    > Qualified: 1. Mexico (7 pts), 2. Canada (5 pts)
```


Option 2: Chronological by Matchday (Best for Following the Tournament Day-by-Day)

If you type matches live as they happen each day on TV, organizing by ▫ Matchday first and adding a [Grp A] tag on the match line prevents you from constantly scrolling up and down between 12 different groups.

```
■ WORLD CUP 2026 — GROUP STAGE

  ▫ Matchday 1

    Thu 11 Jun | 21:00 | [Grp A] Mexico 2 - 1 South Korea
      @ Estadio Azteca, Mexico City
      * Gimenez 22', Alvarez 68' | Son 41'

    Fri 12 Jun | 00:00 | [Grp A] Canada 1 - 1 Poland
      @ BMO Field, Toronto
      * David 55' | Lewandowski 79'

    Fri 12 Jun | 21:00 | [Grp B] USA 3 - 0 Wales
      @ SoFi Stadium, Los Angeles
      * Pulisic 12', 64', Weah 81'
```

Transitioning to the Knockout Stage

Whichever option you choose for the groups, you can smoothly switch to the knockout rounds using the exact same ▦ stage header and ▫ round subheaders:

```
  ▦ KNOCKOUT STAGE

    ▫ Round of 32
      Sun 28 Jun | 18:00 | 1A vs 2B
        @ SoFi Stadium, Los Angeles

    ▫ Final
      Sun 19 Jul | 21:00 | Winner SF1 vs Winner SF2
        @ MetLife Stadium, New York/New Jersey
```
