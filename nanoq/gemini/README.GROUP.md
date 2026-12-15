To handle multi-stage tournaments, group tables, and two-legged knockout ties in MicroFootball.TXT, you can extend the existing ▪ hierarchy and add two lightweight inline markers. This keeps the format flat, easy to diff in Git, and free of nested indentation trees.

1. Multi-Stage Hierarchy (▪ and ▫)

Use ▪ (filled square) for top-level tournament stages and ▫ (white square) for sub-sections like groups or knockout brackets.
• Syntax:text
▪ Group Stage
▫ Group A

[2026-06-14]
  21:00  Germany {GER}   3-1   Scotland {SCO}   [HT 2-0]   @ Allianz Arena, Munich

▫ Group B
[2026-06-15]
  18:00  Spain {ESP}   2-0   Croatia {CRO}   [HT 2-0]   @ Olympiastadion, Berlin

▪ Knockout Stage
▫ Round of 16
Use code with caution.
• Parser Behavior: Your parser tracks current_stage (from ▪) and current_group (from ▫). When a new ▪ line appears, current_group resets to nil so knockout rounds do not accidentally inherit a group name from earlier in the file.

2. Two-Legged Knockout Ties ([Leg 1] / [Leg 2] + [Agg N-N])

In competitions like the UEFA Champions League or Europa League, ties are played over two legs. Reusing your square bracket [...] metadata slot keeps leg indicators and aggregate scores completely unambiguous.
• Syntax:text
▪ Quarter-finals

[2026-04-08]
  21:00  Arsenal {ENG}   2-2   Bayern München {GER}   [HT 1-1, Leg 1]

[2026-04-16]
  21:00  Bayern München {GER}   1-0   Arsenal {ENG}   [HT 0-0, Leg 2, Agg 3-2]
Use code with caution.
• Handling Extra Time & Away Goals/Penalties on Leg 2:text
[2026-04-17]
  21:00  Manchester City {ENG}   1-1 (3-4 pen)   Real Madrid {ESP}   [HT 0-1, FT 1-1, AET 1-1, Leg 2, Agg 4-4]
Use code with caution.
• Parser Behavior: Inside [...], you already split by commas (,). Adding key-value or keyword recognition for Leg 1, Leg 2, and Agg N-N requires only two extra regex checks inside your bracket parser.

3. Tournament Bracket Placeholders (1A, W49, RU-B)

Before group matches finish, knockout fixtures need placeholders for teams that have not qualified yet. Because your lexer already separates team names from {...} qualifiers, you can write placeholders directly as team names or tag them with {TBD}.
• Clean Shorthand Style:text
▪ Round of 16

[2026-06-29]
  18:00  2A {TBD}   vs   2B {TBD}   @ Olympiastadion, Berlin
  21:00  1A {TBD}   vs   2C {TBD}   @ BVB Stadion, Dortmund
Use code with caution.
• Benefits: Tagging unconfirmed slots with {TBD} tells your database importer not to create fake team records for 1A or 2B while still allowing your UI to render a full tournament bracket.

4. Summary of Structural Markers


Element	Syntax	Example	Parser State / Field
Stage	▪ <Name>	▪ Group Stage	Sets stage, clears group
Group / Round	▫ <Name>	▫ Group A	Sets group
Leg Indicator	[..., Leg N]	[HT 1-0, Leg 1]	leg: 1
Aggregate Score	[..., Agg N-N]	[HT 0-0, Leg 2, Agg 3-2]	aggregate: "3-2"
TBD Slot	<Code> {TBD}	1A {TBD}	Flags team as placeholder


Updating the Ruby Micro-Parser

Here is how you can extend the bracket and header parsing in Ruby to capture stages, groups, legs, and aggregate scores:
ruby
# 1. Header state tracking in your line loop:
if line.start_with?('▪')
  current_stage = line.delete_prefix('▪').strip
  current_group = nil
elsif line.start_with?('▫')
  current_group = line.delete_prefix('▫').strip
end

# 2. Parsing the [...] metadata block into structured fields:
def parse_brackets(raw_brackets)
  meta = { ht: nil, ft: nil, aet: nil, leg: nil, agg: nil }
  return meta unless raw_brackets

  raw_brackets.split(',').map(&:strip).each do |part|
    case part
    when /^HT\s+(\d+-\d+)$/   then meta[:ht]  = $1
    when /^FT\s+(\d+-\d+)$/   then meta[:ft]  = $1
    when /^AET\s+(\d+-\d+)$/  then meta[:aet] = $1
    when /^Leg\s+(\d+)$/i     then meta[:leg] = $1.to_i
    when /^Agg\s+(\d+-\d+)$/i then meta[:agg] = $1
    end
  end

  meta
end
Use code with caution.
If you'd like to keep building out MicroFootball.TXT, let me know:
• Whether you want to write a group standings calculator in Ruby that ranks teams by points, head-to-head, and goal difference
• Or if you want to create a formal EBNF grammar specification document for the format
