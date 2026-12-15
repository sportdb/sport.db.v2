
Here is a design for MicroFootball.TXT (or NanoFootball), a streamlined subset built around the best ideas we discussed.
It keeps the human-friendly look of OpenFootball while removing every parsing ambiguity. Each delimiter has one strict job, and the entire format can be lexed in under 60 lines of Ruby without complex regex lookaheads.

1. Core Syntax Rules

• Delimiters have single roles:
	• [...] = Dates and stage score breakdowns ([2026-06-14], [HT 1-0])
	• {...} = Team qualifiers ({GER}, {Q})
	• (...) = Goal scorers and penalty shootouts ((4-2 pen), (Kane 12'))
	• ▪ or # = Round/stage headers (▪ Group A, ▪ Quarter-finals)
• Two-Space Column Rule: Teams, scores, and kickoff times are separated by two or more spaces (  ). Single spaces stay inside team names (Real Madrid, 1. FC Köln).
• Strict ISO Dates: Dates use [YYYY-MM-DD] so parsers never have to guess year rollovers or localized month names.
• Chronological Scorelines: Final score comes first, followed by optional shootouts (4-2 pen) and explicit stage tags [HT 0-0, FT 1-1].

2. Example File (euro_micro.txt)

text
# UEFA Champions League - Quarter-finals
▪ Quarter-finals

[2026-04-08]
  21:00  Real Madrid {ESP}   2-1   Arsenal {ENG}   [HT 1-0]
         (Vinícius 23', Bellingham 88'; Saka 64')

  21:00  Bayern München {GER}   2-2 (4-3 pen)   Inter Milan {ITA}   [HT 0-1, FT 1-1, AET 2-2]
         (Kane 52', Musiala 104'; Lautaro 19', Thuram 112')

[2026-04-09]
  21:00  Paris Saint-Germain {FRA}   vs   Borussia Dortmund {GER}
Use code with caution.

3. Complete Token Grammar

Every token in MicroFootball fits into one of these 11 clean types:

Token Type	Pattern / Trigger	Example
HEADER	Starts with ▪	▪ Quarter-finals
COMMENT	Starts with #	# Champions League
DATE	[YYYY-MM-DD]	[2026-04-08]
TIME	HH:MM	21:00
TEAM	Text run (single spaces allowed)	Bayern München
QUALIFIER	{...}	{GER}
SCORE	N-N, N-N aet, or vs	2-2 or vs
SHOOTOUT	(N-N pen)	(4-3 pen)
STAGES	[HT ..., FT ..., AET ...]	[HT 0-1, FT 1-1]
GOALS	(...) on indented line	(Kane 52'; Lautaro 19')
NEWLINE	Line break	\n


4. Minimalist Ruby Lexer & Parser (~65 Lines)

Because the delimiters never collide, you can lex and parse a match line with clean, flat pattern matching:
ruby
require 'strscan'

Match = Data.define(:round, :date, :time, :home, :home_qual, :away, :away_qual, :score, :shootout, :stages, :goals)

class MicroFootballParser
  def parse(source)
    matches = []
    current_round = nil
    current_date = nil

    source.each_line do |raw|
      line = raw.strip
      next if line.empty? || line.start_with?('#')

      if line.start_with?('▪')
        current_round = line.delete_prefix('▪').strip
      elsif line.match?(/^\[\d{4}-\d{2}-\d{2}\]$/)
        current_date = line[1..-2]
      elsif line.start_with?('(') && line.end_with?(')') && matches.any?
        # Attach goal line to the previous match
        matches[-1] = matches[-1].with(goals: parse_goals(line[1..-2]))
      else
        matches << parse_match_line(line, current_round, current_date)
      end
    end

    matches
  end

  private

  def parse_match_line(line, round, date)
    # Split columns by 2 or more spaces
    cols = line.split(/\s{2,}/)
    time = cols.first.match?(/^\d{2}:\d{2}$/) ? cols.shift : nil

    home_raw, score_raw, away_raw, stages_raw = cols
    home, home_qual = extract_team(home_raw)
    away, away_qual = extract_team(away_raw)

    # Extract optional penalty shootout "(4-3 pen)" from score column
    shootout = score_raw[/\(([^)]+pen)\)/, 1]
    score = score_raw.sub(/\s*\([^)]+\)/, '').strip
    stages = stages_raw ? stages_raw[1..-2] : nil

    Match.new(round:, date:, time:, home:, home_qual:, away:, away_qual:, score:, shootout:, stages:, goals: nil)
  end

  def extract_team(str)
    qual = str[/\{([^}]+)\}/, 1]
    name = str.sub(/\s*\{[^}]+\}/, '').strip
    [name, qual]
  end

  def parse_goals(str)
    home_goals, away_goals = str.split(';').map(&:strip)
    { home: home_goals&.split(',')&.map(&:strip) || [], away: away_goals&.split(',')&.map(&:strip) || [] }
  end
end
Use code with caution.

Why This Micro Format Excels

• Zero Backtracking: A parser can classify any line by checking its very first character (#, ▪, [, (, or digit/letter).
• Easy Diffing & Editing: Because every match sits on one clean line with optional goals directly beneath it, Git diffs and manual edits stay readable.
• Drop-in Extensibility: If you ever need extra metadata later (like Referee or Venue), you can reserve Key:: Value indented lines without touching any existing match rules.
If you'd like to take this further, let me know:
• Whether you want to add standings table generation (computing points, goal difference, and rank directly from parsed matches)
• Or if you want a JSON / SQLite exporter wired into the Ruby parser
