Adding venues and city locations to MicroFootball.TXT works best when you keep the same core rule: one unambiguous symbol per concept. Since [], {}, and () are already claimed, the @ symbol is the most natural, readable choice for locations.
Here are the three best ways to add venues and cities without complicating your lexer.

1. The @ Inline Suffix (Best for Tournaments & Neutral Sites)

For tournaments (like a World Cup or Euro) where every match happens in a different city or stadium, append @ Venue, City at the end of the match line after two spaces.
• Syntax:text
[2026-06-14]
  21:00  Germany {GER}   3-1   Scotland {SCO}   [HT 2-0]   @ Allianz Arena, Munich
  18:00  Spain {ESP}   2-0   Croatia {CRO}   @ Olympiastadion, Berlin
Use code with caution.
• City-only shorthand: If you only care about the city, write @ Munich or @ Berlin.
• Lexer rule: Because @ never appears in team names, scores, or stage brackets, your lexer simply matches @\s+(.+)$ at the end of a line and splits on the comma (,) into venue and city.

2. Block-Level @ Header (Best for Single-Venue Matchdays or Youth Tournaments)

If multiple matches on the same day take place at the exact same ground (like a weekend tournament or a single-stadium showcase), allow @ Venue, City on its own line right below the date.
• Syntax:text
[2026-07-12]
@ Wembley Stadium, London
  15:00  Arsenal {ENG}   1-0   Chelsea {ENG}
  19:30  Liverpool {ENG}   2-1   Manchester City {ENG}
Use code with caution.
• Parser behavior: Just like current_date, your parser tracks current_venue and current_city in state. Any match below inherits that location until a new @ line or a new date appears, while an inline @ on a specific match line overrides the block default.

3. Home-Team Default + Inline @ Override (Best for Domestic Leagues)

In a domestic league (like the Bundesliga or Premier League), 99% of matches are played at the home team's regular stadium. Repeating @ Anfield, Liverpool every week adds noise to the text file.
• Syntax: Omit @ for standard home games, and use @ only when a match moves to a neutral ground or temporary stadium.text
[2026-08-22]
  15:30  Liverpool   2-0   Everton
  18:30  Barcelona   1-1   Real Madrid   @ Estadi Olímpic, Barcelona
Use code with caution.
• Parser behavior: When @ is omitted on a match line, venue and city remain nil in the token stream. Your application or database layer can automatically resolve the default stadium from the home team record.

Summary of Location Patterns


Pattern	Example	Best Use Case
Inline @	...   [HT 1-0]   @ San Siro, Milan	International tournaments & cup finals
Block @	@ Red Bull Arena, Salzburg (on its own line)	Multi-game tournament days at one site
Omitted (Default)	Rapid Wien   2-1   Sturm Graz	Regular domestic league schedules


Updating the Ruby Micro-Parser

You can support both block-level and inline @ locations in your existing Ruby parser with just a few extra lines:
ruby
# Inside your line loop:
if line.start_with?('@')
  current_venue, current_city = parse_location(line.delete_prefix('@'))
end

# Inside parse_match_line:
# Check if the last column starts with '@'
if cols.last&.start_with?('@')
  venue, city = parse_location(cols.pop.delete_prefix('@'))
else
  venue, city = current_venue, current_city
end

# Helper method:
def parse_location(str)
  parts = str.split(',').map(&:strip)
  [parts[0], parts[1]] # Returns [venue, city] (city is nil if omitted)
end
Use code with caution.
If you'd like to keep refining MicroFootball.TXT, let me know:
• Whether you want to add standings / league table calculation from parsed match results
• Or if you want to explore team aliases and canonical name mapping (e.g., mapping Man Utd and Manchester United to one ID)
