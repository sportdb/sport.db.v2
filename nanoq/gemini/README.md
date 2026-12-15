Here is a standalone custom lexer in Ruby built specifically for Football.TXT.
It uses Ruby’s built-in StringScanner to scan text line by line. It handles the two-space rule for keeping multi-word team names intact, isolates scores from numbers inside team names (such as 1860 München or Schalke 04), and switches into a dedicated goal-scanning mode inside parentheses.

Custom Ruby Lexer (football_lexer.rb)

ruby
require 'strscan'

Token = Data.define(:type, :value, :line)

class FootballLexer
  def initialize(source)
    @source = source
    @tokens = []
  end

  def tokenize
    @source.each_line.with_index(1) do |raw_line, line_num|
      line = raw_line.chomp
      next if line.strip.empty?

      # Ignore full-line comments
      if line.lstrip.start_with?('#', ';')
        @tokens << Token.new(:COMMENT, line.strip, line_num)
        next
      end

      scan_line(line, line_num)
      @tokens << Token.new(:NEWLINE, "\n", line_num)
    end

    @tokens << Token.new(:EOF, nil, @source.lines.count + 1)
    @tokens
  end

  private

  def scan_line(line, line_num)
    scanner = StringScanner.new(line)
    in_goals = false

    # Check if the line starts with leading indentation (often indicates goals or metadata)
    scanner.skip(/[ \t]+/)

    until scanner.eos?
      # 1. Delimiters: Two or more spaces act as hard column separators
      if scanner.skip(/[ \t]{2,}/)
        next
      end

      # Single space is ignored between distinct tokens (like after a date or score)
      if scanner.skip(/[ \t]/)
        next
      end

      # 2. Structural Markers
      if scanner.scan(/▪|::/)
        @tokens << Token.new(:HEADER_MARK, scanner.matched, line_num)
      elsif scanner.scan(/\(/)
        in_goals = true
        @tokens << Token.new(:LPAREN, '(', line_num)
      elsif scanner.scan(/\)/)
        in_goals = false
        @tokens << Token.new(:RPAREN, ')', line_num)

      # 3. Goal Scorer Sub-Grammar (Active inside parentheses)
      elsif in_goals
        scan_goal_element(scanner, line_num)

      # 4. Bracketed Dates e.g., [Fri Aug/15] or [Aug 15]
      elsif scanner.scan(/\[[^\]]+\]/)
        @tokens << Token.new(:DATE, scanner.matched[1..-2], line_num)

      # 5. Match Scores e.g., 2-1, 0-0, 3-2 (a.e.t.)
      # Must appear before text runs so scores aren't swallowed as text
      elsif scanner.scan(/\d+-\d+(?:\s*\((?:a\.e\.t\.|pen\.|pso)\))?/)
        @tokens << Token.new(:SCORE, scanner.matched, line_num)

      # 6. Kickoff Times e.g., 15:30 or 20.45
      elsif scanner.scan(/\b\d{1,2}[:.]\d{2}\b/)
        @tokens << Token.new(:TIME, scanner.matched, line_num)

      # 7. Text Runs (Team Names, Round Titles, Venues)
      # Consumes characters and SINGLE spaces, stopping at 2+ spaces or structural delimiters
      elsif scanner.scan(/(?:[^\s\(\)\[\]]|[ \t](?![ \t]))+/)
        @tokens << Token.new(:TEXT, scanner.matched.strip, line_num)

      # 8. Fallback for unexpected characters
      else
        @tokens << Token.new(:UNKNOWN, scanner.getch, line_num)
      end
    end
  end

  def scan_goal_element(scanner, line_num)
    if scanner.scan(/;/)
      @tokens << Token.new(:GOAL_SEP, ';', line_num)
    elsif scanner.scan(/,/)
      @tokens << Token.new(:COMMA, ',', line_num)
    # Match minutes including stoppage time (e.g., 45', 90+3')
    elsif scanner.scan(/\d+(?:\+\d+)?'/)
      @tokens << Token.new(:MINUTE, scanner.matched, line_num)
    # Match goal modifiers (own goal, penalty)
    elsif scanner.scan(/\((?:og|pen)\)|\b(?:og|pen)\b/)
      @tokens << Token.new(:GOAL_MOD, scanner.matched, line_num)
    # Player name inside goal block (stops before minutes, commas, semicolons, or closing paren)
    elsif scanner.scan(/[^,;()'\d]+/)
      name = scanner.matched.strip
      @tokens << Token.new(:PLAYER, name, line_num) unless name.empty?
    else
      @tokens << Token.new(:UNKNOWN, scanner.getch, line_num)
    end
  end
end

# --- Example Usage ---
sample_txt = <<~FOOTBALL
  # Bundesliga 2024/25
  ▪ Matchday 1

  [Fri Aug/23]
    20:30  Borussia Mönchengladbach   2-3   Bayer 04 Leverkusen
           (Elvedi 59' Kleindienst 85'; Xhaka 12' Wirtz 38', 90+11' pen)

  [Sat Aug/24]
    15:30  1. FC Köln   1-0   Schalke 04
           (Downs 43')
FOOTBALL

lexer = FootballLexer.new(sample_txt)
lexer.tokenize.each do |token|
  puts format("Line %-2d | %-12s | %s", token.line, token.type, token.value.inspect)
end
Use code with caution.

Key Design Details

• Lookahead Regex for Text Runs: The pattern (?:[^\s\(\)\[\]]|[ \t](?![ \t]))+ allows single spaces inside names like Borussia Mönchengladbach and 1. FC Köln. As soon as it sees two spaces in a row, it stops so the next column (such as the score 2-3) gets tokenized cleanly.
• Modal Scanning (in_goals): Football.TXT changes syntax rules inside parentheses. Toggling in_goals switches the lexer to look for ; (the home/away scorer divider), minute markers (90+11'), and modifiers (pen, og) without breaking normal match lines.
• Modern Ruby Data.define: Using Data.define(:type, :value, :line) creates lightweight, immutable token value objects that are fast to instantiate and easy to pattern-match in a parser (case token in [:SCORE, val, _]).
Would you like to build out the recursive descent parser next to turn these tokens into structured Ruby hashes or match objects, or would you like to expand the lexer to support Level 2 features (like :: metadata blocks, multi-line goal lists, and extra-time/penalty shootouts)?


---

Here is an expanded version of the Ruby lexer that supports Football.TXT Level 2 features. [1] (/goto?url=CAESWwHEIkXXYT4apjblIeYuMto7n7ErZ_bANr4VVCVZLGD6MDD82GnP3-3MKxIYGAwOQ7e51nnTXU0PbArVRVGYY-9ue9roQSLhmPQf6PVa5u25SEd_k9uBMKnNYYA)
To handle richer match reports without breaking Level 1 compatibility, this lexer tracks block state across multiple lines. It now recognizes multi-line goal blocks, Key:: Value match properties (such as Referee::, Attendance::, and Penalties::), discipline events (Yellow Cards::, Sent-off::), and starting lineups with substitutions. [1] (/goto?url=CAESWwHEIkXXYT4apjblIeYuMto7n7ErZ_bANr4VVCVZLGD6MDD82GnP3-3MKxIYGAwOQ7e51nnTXU0PbArVRVGYY-9ue9roQSLhmPQf6PVa5u25SEd_k9uBMKnNYYA)

Expanded Ruby Lexer (football_lexer_l2.rb)

ruby
require 'strscan'

Token = Data.define(:type, :value, :line)

class FootballLexerL2
  # Standard Level 2 property headers
  PROPERTY_KEYS = %w[
    Referee Attendance Venue Stadium
    Penalties Yellow\ Cards Red\ Cards Sent-off
    Lineup Lineups Trainer Coach
  ].freeze

  def initialize(source)
    @source = source
    @tokens = []
    @state = :DEFAULT # :DEFAULT, :GOALS, :PROPERTY_BLOCK
  end

  def tokenize
    @source.each_line.with_index(1) do |raw_line, line_num|
      line = raw_line.chomp

      # Blank lines reset multi-line property blocks
      if line.strip.empty?
        @state = :DEFAULT if @state == :PROPERTY_BLOCK
        next
      end

      # Full-line comments
      if line.lstrip.start_with?('#', ';')
        @tokens << Token.new(:COMMENT, line.strip, line_num)
        next
      end

      scan_line(line, line_num)
      @tokens << Token.new(:NEWLINE, "\n", line_num)
    end

    @tokens << Token.new(:EOF, nil, @source.lines.count + 1)
    @tokens
  end

  private

  def scan_line(line, line_num)
    scanner = StringScanner.new(line)
    indent = scanner.scan(/[ \t]+/)&.length || 0

    # Exit a property block if indentation drops back to column 0
    if @state == :PROPERTY_BLOCK && indent == 0 && !line.include?('::')
      @state = :DEFAULT
    end

    until scanner.eos?
      # 1. Column separator (2+ spaces) or insignificant single space
      next if scanner.skip(/[ \t]{2,}/) || scanner.skip(/[ \t]/)

      # 2. Multi-line Goal Block Transitions
      if @state == :GOALS
        if scanner.scan(/\)/)
          @state = :DEFAULT
          @tokens << Token.new(:RPAREN, ')', line_num)
        else
          scan_goal_element(scanner, line_num)
        end
        next
      end

      # 3. Round / Stage Outlines (Must start with ▪, ▫, or ::)
      if indent == 0 && scanner.scan(/▪|▫|::/)
        @tokens << Token.new(:HEADER_MARK, scanner.matched, line_num)

      # 4. Level 2 Property Headers (e.g., "Referee::", "Penalties::", "Yellow Cards::")
      elsif scanner.scan(/([A-Za-z][A-Za-z\s\-]+)::(?!\S)/)
        key = scanner[1].strip
        @tokens << Token.new(:PROP_KEY, key, line_num)
        @state = :PROPERTY_BLOCK

      # 5. Start of Goal Scorer Block
      elsif scanner.scan(/\(/)
        @state = :GOALS
        @tokens << Token.new(:LPAREN, '(', line_num)

      # 6. Bracketed Dates e.g., [Fri Aug/23]
      elsif scanner.scan(/\[[^\]]+\]/)
        @tokens << Token.new(:DATE, scanner.matched[1..-2], line_num)

      # 7. Match Scores including HT, AET, and Penalty Shootouts
      # Examples: 2-1, 1-1 (0-0), 3-3 a.e.t. (1-1, 0-0), 4-3 pen.
      elsif scanner.scan(/\d+-\d+(?:\s*(?:a\.e\.t\.|pen\.|pso))?(?:\s*\(\d+-\d+(?:,\s*\d+-\d+)?\))?/)
        @tokens << Token.new(:SCORE, scanner.matched.strip, line_num)

      # 8. Kickoff Times e.g., 20:30 or 20.45
      elsif scanner.scan(/\b\d{1,2}[:.]\d{2}\b/)
        @tokens << Token.new(:TIME, scanner.matched, line_num)

      # 9. Inside Property Blocks (Lineups, Substitutions, Penalties, Cards)
      elsif @state == :PROPERTY_BLOCK
        scan_property_element(scanner, line_num)

      # 10. Versus separator ("v" or "vs" surrounded by spaces)
      elsif scanner.scan(/\bv(?:s\.?)?(?=\s{2,}|\s*$)/)
        @tokens << Token.new(:VS, scanner.matched, line_num)

      # 11. General Text Runs (Team names, round names, stadium names)
      elsif scanner.scan(/(?:[^\s\(\)\[\]]|[ \t](?![ \t]))+/)
        @tokens << Token.new(:TEXT, scanner.matched.strip, line_num)

      else
        @tokens << Token.new(:UNKNOWN, scanner.getch, line_num)
      end
    end
  end

  # Sub-lexer for (...) goal lists (supports multi-line blocks)
  def scan_goal_element(scanner, line_num)
    if scanner.scan(/;/)
      @tokens << Token.new(:GOAL_SEP, ';', line_num)
    elsif scanner.scan(/,/)
      @tokens << Token.new(:COMMA, ',', line_num)
    # Minutes with optional stoppage time (e.g., 45', 90+3', 118')
    elsif scanner.scan(/\d+(?:\+\d+)?'/)
      @tokens << Token.new(:MINUTE, scanner.matched, line_num)
    # Inline goal tags: (og), (pen), og, pen
    elsif scanner.scan(/\((?:og|pen)\)|\b(?:og|pen)\b/)
      @tokens << Token.new(:GOAL_MOD, scanner.matched, line_num)
    elsif scanner.scan(/[^,;()'\d]+/)
      name = scanner.matched.strip
      @tokens << Token.new(:PLAYER, name, line_num) unless name.empty?
    else
      @tokens << Token.new(:UNKNOWN, scanner.getch, line_num)
    end
  end

  # Sub-lexer for Level 2 metadata, lineups, and penalty shootouts
  def scan_property_element(scanner, line_num)
    if scanner.scan(/;/)
      @tokens << Token.new(:TEAM_SEP, ';', line_num)
    elsif scanner.scan(/,/)
      @tokens << Token.new(:COMMA, ',', line_num)
    # Substitution brackets e.g., (67' Müller) or (46' Inacio)
    elsif scanner.scan(/\(\d+(?:\+\d+)?'[^)]+\)/)
      @tokens << Token.new(:SUB_EVENT, scanner.matched, line_num)
    # Penalty shootout outcome markers
    elsif scanner.scan(/\((?:goal|miss|saved|post)\)/)
      @tokens << Token.new(:PEN_OUTCOME, scanner.matched, line_num)
    # Card or event minute e.g., 42' or 88' (2nd yellow)
    elsif scanner.scan(/\d+(?:\+\d+)?'(?:\s*\([^)]+\))?/)
      @tokens << Token.new(:MINUTE, scanner.matched, line_num)
    # Home/Away team prefix inside property blocks e.g., "Germany:" or "Spain:"
    elsif scanner.scan(/[A-Za-zÀ-ÿ0-9\s\.\-]+:(?=\s)/)
      @tokens << Token.new(:TEAM_PREFIX, scanner.matched.chomp(':').strip, line_num)
    # Player name, referee name, or venue text
    elsif scanner.scan(/[^,;()\d':]+/)
      val = scanner.matched.strip
      @tokens << Token.new(:PROP_TEXT, val, line_num) unless val.empty?
    else
      @tokens << Token.new(:UNKNOWN, scanner.getch, line_num)
    end
  end
end

# --- Example Usage with Level 2 Features ---
sample_l2 = <<~FOOTBALL
  # Euro 2024 - Quarter-finals
  ▪ Quarter-finals

  [Fri Jul/5]
    18:00  Spain   2-1 a.e.t. (1-1, 0-0)   Germany
           (Olmo 51' Merino 119';
            Wirtz 89')
           Referee:: Anthony Taylor (England)
           Attendance:: 54,000
           Yellow Cards:: Spain: Le Normand 29', Torres 74'; Germany: Rüdiger 13', Raum 28'
           Sent-off:: Spain: Carvajal 120+6' (2nd yellow)
           Lineups::
             Spain: Unai Simón - Carvajal, Le Normand (46' Nacho), Laporte, Cucurella - Rodri, Fabián Ruiz
             Germany: Neuer - Kimmich, Rüdiger, Tah (80' Müller), Raum (57' Mittelstädt) - Can (46' Andrich), Kroos
FOOTBALL

lexer = FootballLexerL2.new(sample_l2)
lexer.tokenize.each do |token|
  puts format("Line %-2d | %-13s | %s", token.line, token.type, token.value.inspect)
end
Use code with caution.

What Was Added

• Multi-line State Machine (@state): Instead of resetting at every newline, @state persists across lines. Goal blocks (...) can wrap onto multiple lines cleanly, and indented Lineups:: or Penalties:: blocks stay in :PROPERTY_BLOCK mode until a blank line or unindented line appears.
• Complex Scorelines: The :SCORE rule now captures full-time, extra-time (a.e.t.), penalty shootouts (pen.), and nested half-time/regulation scores like 2-1 a.e.t. (1-1, 0-0).
• Level 2 Match Properties: Detects Key:: headers (Referee::, Yellow Cards::, Sent-off::, Lineups::) and switches to scan_property_element to separate home/away teams (;), substitution events ((46' Nacho)), and card minutes (120+6' (2nd yellow)).
• Explicit v / vs Separator: Recognizes v or vs between team names when fixtures are listed before a match is played (e.g., Arsenal v Chelsea). [1] (/goto?url=CAESWwHEIkXXYT4apjblIeYuMto7n7ErZ_bANr4VVCVZLGD6MDD82GnP3-3MKxIYGAwOQ7e51nnTXU0PbArVRVGYY-9ue9roQSLhmPQf6PVa5u25SEd_k9uBMKnNYYA)
If you want to keep building on this, let me know whether you'd like to:
Write a parser that consumes these tokens and builds a structured Ruby Match objectAdd error recovery and line/column diagnostics for malformed Football.TXT files
