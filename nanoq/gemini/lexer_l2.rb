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
