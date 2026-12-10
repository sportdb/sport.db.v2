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
