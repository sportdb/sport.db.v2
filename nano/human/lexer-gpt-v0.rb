
# frozen_string_literal: true

#
# Lexer for Nano Football.TXT
#
# Specification:
#   https://openfootball.github.io/spec/nano/
#
# Usage:
#
#   lexer = NanoLexer.new(File.read('football.txt'))
#   tokens = lexer.tokenize
#
# Token types:
#
#   :BLANK
#   :H1 ... :H6
#   :ROUND_HEADER
#   :DATE_HEADER
#   :DATE
#   :TIME
#   :TEAM
#   :VS
#   :SCORE
#   :SCORE_FULL
#   :STATUS
#   :GEO
#   :END
#
# All tokens include:
#   type, value, line, col
#

require 'strscan'


class NanoLexer

  # -- value objects -------------------------------------------------

  Token = Struct.new(:type, :value, :line, :col) do
    def to_s
      value.nil? ? type.to_s : "#{type}(#{value.inspect})"
    end
  end


  Score = Struct.new(
    :score,  # reported result [home, away]
    :aet,    # after extra time?
    :ft,     # full-time result [home, away]
    :ht,     # half-time result [home, away]
    :pen,    # penalty shootout [home, away]
    keyword_init: true
  )


  # -- errors --------------------------------------------------------

  class Error < StandardError
    attr_reader :line, :col

    def initialize(message, line:, col:)
      @line = line
      @col = col
      super("line #{line}, col #{col}: #{message}")
    end
  end


  # -- regular expressions -------------------------------------------

  SPACE = /[ \t]+/

  DATE = /\d{4}-\d{2}-\d{2}(?![\d-])/
  TIME = /\d{1,2}:\d{2}(?!\d)/

  PAIR = /(\d{1,2})-(\d{1,2})/

  AET = /a\.?e\.?t\.?(?![[:alnum:]])/i
  PEN = /(?:pen\.?|p)(?![[:alnum:]])/i

  HEADING = /
    \A[ \t]*
    (?<markers>={1,6})
    [ \t]*
    (?<text>[^=].*?|\S)
    [ \t]*
    (?:=+[ \t]*)?
    \z
  /x

  ROUND = /
    \A[ \t]*
    (?<markers>▪{1,3})
    [ \t]+
    (?<text>[^:|]+?)
    (?:[ \t]+▪+)?
    [ \t]*
    \z
  /x

  DATE_HEADER = /\A[ \t]*(#{DATE})[ \t]*\z/

  # -- initialization ------------------------------------------------

  def initialize(text)
    @text = text.to_s
  end


  # -- public interface ----------------------------------------------

  def tokenize
    @tokens = []

    @text.each_line.with_index(1) do |line, lineno|
      @lineno = lineno

      # Remove newline and trailing whitespace.
      line = line.sub(/\r?\n\z/, '')
      line = line.sub(/[ \t]+\z/, '')

      # Preserve blank lines as tokens.
      if line.match?(/\A[ \t]*\z/)
        emit(:BLANK, nil, 1)
        next
      end

      # Full-line comments.
      next if line.match?(/\A[ \t]*#/)

      # Inline comments require whitespace before '#'.
      line = line.sub(/[ \t]+#+.*\z/, '')
      line = line.sub(/[ \t]+\z/, '')

      next if line.empty?

      if (m = HEADING.match(line))
        level = m[:markers].length
        emit(:"H#{level}", m[:text].strip, m.begin(:markers) + 1)

      elsif (m = ROUND.match(line))
        emit(:ROUND_HEADER, m[:text].strip, m.begin(:markers) + 1)

      elsif (m = DATE_HEADER.match(line))
        emit(:DATE_HEADER, m[1], line.index(m[1]) + 1)

      else
        lex_match(line)
      end
    end

    @tokens
  end


  # -- token handling ------------------------------------------------

  def emit(type, value = nil, col = 1)
    @tokens << Token.new(type, value, @lineno, col)
  end


  # -- match line ----------------------------------------------------

  def lex_match(line)
    ss = StringScanner.new(line)

    # Ignore indentation.
    ss.skip(SPACE)

    # Optional date.
    if ss.check(DATE)
      col = ss.pos + 1
      emit(:DATE, ss.scan(DATE), col)
      ss.skip(SPACE)
    end

    # Optional kickoff time.
    if ss.check(TIME)
      col = ss.pos + 1
      emit(:TIME, ss.scan(TIME), col)
      ss.skip(SPACE)
    end

    # The remaining line must contain:
    #
    #   home v away [optional attributes]
    #
    # Find the first whitespace-delimited "v" separator.
    rest = ss.rest

    m = /\A(.+?)\s+v\s+(.+)\z/.match(rest)

    error('expected home team, " v ", and away team', ss.pos + 1) unless m

    home = m[1].strip
    away_and_attributes = m[2]

    error('empty home team', ss.pos + 1) if home.empty?

    # Locate the beginning of optional match attributes.
    #
    # Attributes begin with:
    #   score
    #   [status]
    #   @ venue
    #
    # A team name may contain digits and hyphens, so only
    # recognize a score when it is a separate whitespace-delimited
    # element.

    attr_match = /
      \s+
      (?=
        \d{1,2}-\d{1,2}(?:\s|,|\z|\()
        |
        \[
        |
        @
      )
    /x.match(away_and_attributes)

    if attr_match
      away = away_and_attributes[0...attr_match.begin(0)].strip
      attributes = away_and_attributes[attr_match.end(0)..]
    else
      away = away_and_attributes.strip
      attributes = ''
    end

    error('empty away team', ss.pos + 1) if away.empty?

    # Team tokens.
    home_col = line.index(home)
    away_col = line.index(away, home_col + home.length)

    emit(:TEAM, home, home_col + 1)
    emit(:VS, nil, line.index('v', home_col + home.length) + 1)
    emit(:TEAM, away, away_col + 1)

    # Parse optional attributes.
    lex_attributes(attributes, away_col + away.length + 1)

    emit(:END, nil, line.length + 1)
  end


  # -- optional match attributes -------------------------------------

  def lex_attributes(text, start_col)
    ss = StringScanner.new(text)
    ss.skip(SPACE)

    # Score.
    if score = scan_score(ss)
      type = score.aet || score.ft || score.ht || score.pen ?
        :SCORE_FULL : :SCORE

      emit(type, score, start_col + ss.pos - score.raw_length.to_i)
      ss.skip(SPACE)
    end

    # Match status.
    if ss.check(/\[[^\]]+\]/)
      col = start_col + ss.pos
      status = ss.scan(/\[([^\]]+)\]/)
      emit(:STATUS, status[1...-1].strip, col)
      ss.skip(SPACE)
    end

    # Venue / geographic hierarchy.
    if ss.check(/@/)
      col = start_col + ss.pos
      ss.getch
      ss.skip(SPACE)

      geo = []

      loop do
        name = ss.scan(/[^,]+/)
        break unless name

        geo << name.strip
        break unless ss.scan(/,[ \t]*/)
      end

      error('empty venue name', col) if geo.empty? || geo.any?(&:empty?)

      emit(:GEO, geo, col)
      ss.skip(SPACE)
    end

    error("unexpected text #{ss.rest.inspect}", start_col + ss.pos) unless ss.eos?
  end


  # -- score parser --------------------------------------------------

  def scan_score(ss)
    return nil unless ss.check(PAIR)

    # Work out whether this is a standalone penalty score.
    first_pair = ss.check(PAIR)
    remaining = ss.string[ss.pos + first_pair.length..]

    if remaining =~ /\A[ \t]+#{PEN}/
      pair = parse_pair(ss.scan(PAIR))
      ss.skip(SPACE)
      ss.scan(PEN)

      return Score.new(
        score: nil,
        aet: false,
        pen: pair
      )
    end

    # Normal reported result.
    reported = parse_pair(ss.scan(PAIR))

    result = Score.new(
      score: reported,
      aet: false,
      ft: nil,
      ht: nil,
      pen: nil
    )

    # Optional extra-time marker.
    if ss.scan(AET)
      result.aet = true
    end

    # Optional parenthesized score information.
    #
    # Normal match:
    #   2-1 (1-0)       => score / HT
    #
    # After extra time:
    #   2-2 aet (1-1)   => ET / FT
    #   2-2 aet (1-1, 0-0) => ET / FT / HT

    if ss.scan(/[ \t]*\([ \t]*/)
      first = scan_pair(ss)

      error('expected score inside parentheses', ss.pos + 1) unless first

      if ss.scan(/[ \t]*,[ \t]*/)
        second = scan_pair(ss)

        error('expected second score inside parentheses', ss.pos + 1) unless second

        result.ft = first
        result.ht = second
      else
        result.aet ? result.ft = first : result.ht = first
      end

      error('expected closing parenthesis', ss.pos + 1) unless ss.scan(/[ \t]*\)/)
    end

    # Optional penalty shootout.
    if ss.scan(/[ \t]*,[ \t]*/)
      penalty = scan_pair(ss)

      error('expected penalty score', ss.pos + 1) unless penalty
      ss.skip(SPACE)

      error('expected pen or p after penalty score', ss.pos + 1) unless ss.scan(PEN)

      result.pen = penalty
    end

    result
  end


  def scan_pair(ss)
    raw = ss.scan(PAIR)
    raw ? parse_pair(raw) : nil
  end


  def parse_pair(raw)
    m = PAIR.match(raw)
    [m[1].to_i, m[2].to_i]
  end


  # -- errors --------------------------------------------------------

  def error(message, col)
    raise Error.new(
      message,
      line: @lineno,
      col: col
    )
  end

end # class NanoLexer
