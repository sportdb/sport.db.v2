##
## q: thanks. can you write a version without StringScanner
##     and track errors instead of raising execption.
##     other improvements welcome.


=begin

lexer = NanoLexer.new(File.read('football.txt'))

tokens = lexer.tokenize

puts "Tokens:   #{tokens.size}"
puts "Errors:   #{lexer.errors.size}"
puts "Warnings: #{lexer.warnings.size}"

lexer.errors.each do |error|
  warn error
end



= Premier League

▪ Matchday 1

2025-08-15
20:00 Arsenal v Chelsea 2-1
20:00 Arsenal v Chelsea 2-1 (1-0)
20:00 Arsenal v Chelsea 2-2 aet
20:00 Arsenal v Chelsea 2-2 aet (1-1)
20:00 Arsenal v Chelsea 2-2 aet (1-1, 0-0)
20:00 Arsenal v Chelsea 2-2 aet (1-1, 0-0), 5-4 pen
20:00 Arsenal v Chelsea 1-1, 3-4 pen
20:00 Arsenal v Chelsea 3-4 pen
20:00 Arsenal v Chelsea [postponed]
20:00 Arsenal v Chelsea [played] @ Emirates Stadium, London
=end




# frozen_string_literal: true

#
# Nano Football.TXT Lexer
#
# https://openfootball.github.io/spec/nano/
#
# Usage:
#
#   lexer = NanoLexer.new(File.read('football.txt'))
#   tokens = lexer.tokenize
#
#   lexer.errors.each do |error|
#     warn error
#   end
#
#   lexer.warnings.each do |warning|
#     warn warning
#   end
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
# No external dependencies.
# No exceptions for ordinary lexical errors.
#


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


  Diagnostic = Struct.new(
    :message,
    :line,
    :col,
    keyword_init: true
  ) do

    def to_s
      "line #{line}, col #{col}: #{message}"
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
    (?<text>.+?)
    [ \t]*
    (?:=+[ \t]*)?
    \z
  /x

  ROUND = /
    \A[ \t]*
    (?<markers>▪{1,3})
    [ \t]+
    (?<text>.+?)
    [ \t]*
    \z
  /x

  DATE_HEADER = /\A[ \t]*(#{DATE})[ \t]*\z/


  # -- initialization ------------------------------------------------

  attr_reader :tokens, :errors, :warnings

  def initialize(text)
    @text = text.to_s

    @tokens = []
    @errors = []
    @warnings = []
  end


  # -- public interface ----------------------------------------------

  def tokenize
    @tokens.clear
    @errors.clear
    @warnings.clear

    @text.each_line.with_index(1) do |line, lineno|
      @lineno = lineno
      lex_line(line)
    end

    @tokens
  end


  # -- line handling -------------------------------------------------

  def lex_line(line)

    # Remove line ending, supporting Unix and Windows files.
    line = line.sub(/\r?\n\z/, '')

    # Remove trailing whitespace.
    line = line.sub(/[ \t]+\z/, '')

    # Blank line.
    if line.match?(/\A[ \t]*\z/)
      emit(:BLANK, nil, 1)
      return
    end

    # Full-line comment.
    return if line.match?(/\A[ \t]*#/)

    # Inline comment. A comment marker must be preceded by whitespace.
    line = line.sub(/[ \t]+#+.*\z/, '')
    line = line.sub(/[ \t]+\z/, '')

    return if line.empty?

    # Heading.
    if (m = HEADING.match(line))
      level = m[:markers].length
      emit(:"H#{level}", m[:text].strip, m.begin(:markers) + 1)
      return
    end

    # Round header.
    if (m = ROUND.match(line))
      emit(:ROUND_HEADER, m[:text].strip, m.begin(:markers) + 1)
      return
    end

    # Standalone date.
    if (m = DATE_HEADER.match(line))
      emit(:DATE_HEADER, m[1], line.index(m[1]) + 1)
      return
    end

    # Otherwise, a match line.
    lex_match(line)

  end


  # -- match line ----------------------------------------------------

  def lex_match(line)

    text = line
    offset = 0

    # Ignore indentation.
    leading = text[/\A[ \t]*/]
    offset += leading.length
    text = text[leading.length..]

    # Optional date.
    if (m = /\A#{DATE}(?=[ \t]|\z)/.match(text))
      emit(:DATE, m[0], offset + 1)
      offset += m[0].length
      text = text[m[0].length..]

      spaces = text[/\A[ \t]*/]
      offset += spaces.length
      text = text[spaces.length..]
    end

    # Optional time.
    if (m = /\A#{TIME}(?=[ \t]|\z)/.match(text))
      emit(:TIME, m[0], offset + 1)
      offset += m[0].length
      text = text[m[0].length..]

      spaces = text[/\A[ \t]*/]
      offset += spaces.length
      text = text[spaces.length..]
    end

    # Find the first " v " separator.
    separator = /[ \t]+v[ \t]+/.match(text)

    unless separator
      add_error('expected home team, " v ", and away team', offset + 1)
      return
    end

    home = text[0...separator.begin(0)].strip
    away_part = text[separator.end(0)..]

    if home.empty?
      add_error('missing home team', offset + 1)
      return
    end

    # Find the beginning of optional attributes.
    #
    # Attributes:
    #   score
    #   [status]
    #   @ venue
    #
    # The first part of the away team is everything before
    # the first recognizable attribute.

    attr_pattern = /
      [ \t]+
      (?=
        \d{1,2}-\d{1,2}(?:[ \t]|\z|\(|,)
        |
        \[
        |
        @
      )
    /x

    attr_match = attr_pattern.match(away_part)

    if attr_match
      away = away_part[0...attr_match.begin(0)].strip
      attributes = away_part[attr_match.end(0)..]
      attr_offset = offset + separator.end(0) + attr_match.end(0)
    else
      away = away_part.strip
      attributes = ''
      attr_offset = offset + separator.end(0) + away_part.length
    end

    if away.empty?
      add_error('missing away team', offset + separator.end(0) + 1)
      return
    end

    # Team tokens.
    home_col = offset + 1
    away_col = offset + separator.end(0) + away_part.index(away)

    emit(:TEAM, home, home_col)
    emit(:VS, nil, offset + separator.begin(0) + 1)
    emit(:TEAM, away, away_col)

    # Optional attributes.
    lex_attributes(attributes, attr_offset)

    # End-of-line token.
    emit(:END, nil, line.length + 1)

  end


  # -- attributes ----------------------------------------------------

  def lex_attributes(text, offset)

    rest = text.dup
    pos = 0

    skip_spaces = lambda do
      spaces = rest[/\A[ \t]*/]
      pos += spaces.length
      rest = rest[spaces.length..]
    end

    skip_spaces.call

    # Score.
    if score_result = parse_score(rest, offset + pos)

      score, consumed, full_score = score_result

      emit(
        full_score ? :SCORE_FULL : :SCORE,
        score,
        offset + pos + 1
      )

      rest = rest[consumed..]
      pos += consumed
      skip_spaces.call
    end

    # Status.
    if (m = /\A\[([^\]]+)\]/.match(rest))
      status = m[1].strip

      if status.empty?
        add_error('empty match status', offset + pos + 1)
      else
        emit(:STATUS, status, offset + pos + 1)
      end

      pos += m[0].length
      rest = rest[m[0].length..]
      skip_spaces.call
    end

    # Venue / geographic hierarchy.
    if rest.start_with?('@')
      geo_col = offset + pos + 1

      rest = rest[1..]
      pos += 1

      spaces = rest[/\A[ \t]*/]
      rest = rest[spaces.length..]
      pos += spaces.length

      geo = rest.split(',').map(&:strip)

      if geo.empty? || geo.any?(&:empty?)
        add_error('invalid or empty venue name', geo_col)
      else
        emit(:GEO, geo, geo_col)
      end

      pos += rest.length
      rest = ''
    end

    skip_spaces.call

    unless rest.empty?
      add_error("unexpected text #{rest.inspect}", offset + pos + 1)
    end

  end


  # -- score recognition ---------------------------------------------

  # Returns:
  #
  #   [Score, consumed_characters, full_score?]
  #
  # Or nil when no score starts at the beginning of the text.
  #
  # Examples:
  #
  #   2-1
  #   2-1 (1-0)
  #   2-2 aet (1-1)
  #   2-2 aet (1-1, 0-0)
  #   2-2 aet (1-1, 0-0), 5-4 pen
  #   1-1, 3-4 pen
  #   3-4 pen

  def parse_score(text, col)

    # Penalty-only result.
    if (m = /\A#{PAIR}[ \t]+#{PEN}/.match(text))
      score = Score.new(
        score: nil,
        aet: false,
        ft: nil,
        ht: nil,
        pen: pair(m[1], m[2])
      )

      return [score, m[0].length, true]
    end

    # Basic result.
    m = /\A#{PAIR}(?![\d-])/.match(text)
    return nil unless m

    reported = pair(m[1], m[2])
    consumed = m[0].length

    score = Score.new(
      score: reported,
      aet: false,
      ft: nil,
      ht: nil,
      pen: nil
    )

    rest = text[consumed..]

    # Optional AET marker.
    if (aet = /\A[ \t]+#{AET}/.match(rest))
      score.aet = true
      consumed += aet[0].length
      rest = text[consumed..]
    end

    # Optional parenthesized score information.
    #
    # Without AET:
    #   reported result (half-time result)
    #
    # With AET:
    #   reported result aet (full-time result)
    #   reported result aet (full-time result, half-time result)

    if (m = /\A[ \t]*\([ \t]*#{PAIR}[ \t]*\)/.match(rest))

      score.aet ? score.ft = pair(m[1], m[2]) :
                  score.ht = pair(m[1], m[2])

      consumed += m[0].length
      rest = text[consumed..]

    elsif (m = /\A[ \t]*\([ \t]*#{PAIR}[ \t]*,[ \t]*#{PAIR}[ \t]*\)/.match(rest))

      score.ft = pair(m[1], m[2])
      score.ht = pair(m[3], m[4])

      consumed += m[0].length
      rest = text[consumed..]

    end

    # Optional penalty result.
    if (m = /\A[ \t]*,[ \t]*#{PAIR}[ \t]+#{PEN}/.match(rest))

      score.pen = pair(m[1], m[2])
      consumed += m[0].length

    end

    full_score = score.aet ||
                 !score.ft.nil? ||
                 !score.ht.nil? ||
                 !score.pen.nil?

    [score, consumed, full_score]

  end


  # -- helpers -------------------------------------------------------

  def pair(home, away)
    [home.to_i, away.to_i]
  end


  def emit(type, value = nil, col = 1)
    @tokens << Token.new(type, value, @lineno, col)
  end


  def add_error(message, col = 1)
    @errors << Diagnostic.new(
      message: message,
      line: @lineno,
      col: col
    )
  end


  def add_warning(message, col = 1)
    @warnings << Diagnostic.new(
      message: message,
      line: @lineno,
      col: col
    )
  end

end # class NanoLexer
