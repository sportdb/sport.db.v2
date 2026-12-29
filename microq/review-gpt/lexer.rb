module Nano

class Lexer

  attr_reader :tokens, :errors

  def initialize(txt)
    @source_txt = txt
  end


  class LineError < StandardError
    attr_reader :line, :col

    def initialize(msg, line, col)
      super(msg)
      @line = line
      @col  = col
    end
  end


  def fail!(msg, line:, col:)
    raise LineError.new(msg, line, col)
  end


  def error(msg, line:, col:)
    @errors << Diag.new(
      msg:  msg,
      line: line,
      col:  col
    )
  end


  def emit(type, value=nil, col=1, line: @lineno)
    @pending << Token.new(
      type,
      value: value,
      line:  line,
      col:   col
    )
  end


  ## Replace inline comments with spaces.
  ## Keep full-line comments for the tokenizer to skip.
  ## Preserve character positions and line endings.

  def self.preproc(txt)
    txt.gsub(/[^\r\n]+/) do |line|
      next line if line.match?(START_COMMENT_RE)

      line.sub(INLINE_COMMENT_RE) do |comment|
        ' ' * comment.length
      end
    end
  end


####
## scanner and position helpers
#####

  def current_col
    @ss.charpos - @line_start + 1
  end


  def skip_spaces
    @ss.skip(SPACES_RE)
  end


  def current_line
    @ss.check(/[^\r\n]*/).to_s
  end


  def scan_newline
    if @ss.scan(/\r?\n/)
      @lineno += 1
      @line_start = @ss.charpos
      true
    else
      false
    end
  end


  def skip_to_eol
    @ss.skip(/[^\r\n]*/)
    scan_newline
  end


  def at_eol?
    !!@ss.check(/\r?\n|\z/)
  end


  ## Called after a potentially multiline token,
  ## e.g. STATUS.

  def advance_position(str)
    return unless str.include?("\n")

    @lineno += str.count("\n")

    last_nl = str.rindex("\n")

    @line_start =
      @ss.charpos - (str.length - last_nl - 1)
  end


  def original_line(lineno)
    @source_lines[lineno - 1].to_s.sub(/\r?\n\z/, '')
  end


  ###########
  ## Main tokenizer
  ####

def tokenize
    @tokens = []
    @errors = []

    @source_lines = @source_txt.lines

    @txt = self.class.preproc(@source_txt)

    ## The one and only StringScanner.
    @ss = StringScanner.new(@txt, fixed_anchor: true)

    @lineno = 1
    @line_start = 0

    until @ss.eos?
      @pending = []

      line = current_line
      line = line.rstrip

      ## Skip full-line comments.
      ## Do NOT emit BLANK tokens for comments.
      if line.match?(START_COMMENT_RE)
        skip_to_eol
        next
      end

      begin
        if line.empty?
          emit :BLANK
          skip_to_eol

        elsif line.lstrip.start_with?('=')
          lex_heading(line)
          skip_to_eol

        elsif (m = ROUND_DATE_HEADER_RE.match(line))
          rounds = m[:round_text].split(',').map(&:strip)

          emit :ROUND_HEADER, rounds, m.begin(:marker) + 1

          emit :DATE_HEADER,
               _build_date(m),
               m.begin(:date) + 1

          skip_to_eol

        elsif (m = ROUND_HEADER_RE.match(line))
          emit :ROUND_HEADER,
               _build_round(m),
               m.begin(:marker) + 1

          skip_to_eol

        elsif (m = DATE_HEADER_RE.match(line))
          emit :DATE_HEADER,
               _build_date(m),
               m.begin(:date) + 1

          skip_to_eol

        else
          lex_match
          scan_newline
        end

        ## Commit only successfully recognized tokens.
        @tokens.concat(@pending)

      rescue LineError => ex
        ## All-or-nothing.
        @pending.clear

        error(ex.message, line: ex.line, col: ex.col)

        @tokens << Token.new(
          :ERROR,
          value: original_line(ex.line),
          line:  ex.line,
          col:   ex.col
        )

        skip_to_eol
      end
    end

    @tokens
  end


  def lex_heading(line)
    if (m = HEADING_RE.match(line))
      heading_level = m[:marker].size

      emit :"H#{heading_level}",
           m[:text],
           m.begin(:marker) + 1
    else
      pos = line.index('=')

      fail!(
        "broken heading '#{line[pos..-1]}'",
        line: @lineno,
        col: pos + 1
      )
    end
  end


  def _alpha?(str)
    str.match?(/\p{L}/)
  end



  def lex_match_metadata
    found_any = false

    loop do
      found = false

      ## DATE
      col = current_col

      if @ss.scan(DATE_RE)
        emit :DATE, _build_date(@ss), col

        found = found_any = true
        skip_spaces
      end

      ## TIME
      col = current_col

      if @ss.scan(TIME_RE)
        emit :TIME,
             _build_time(@ss, line: @lineno, col: col),
             col

        found = found_any = true
        skip_spaces
      end

      ## GEO
      col = current_col

      if @ss.scan(GEO_NAMES_RE)
        emit :GEO, _build_geo(@ss), col

        found = found_any = true
        skip_spaces
      end

      break unless found

      ## Metadata may continue on the next physical line.
      if at_eol?
        break unless scan_newline

        skip_spaces
      end
    end

    found_any
  end


def lex_match
    skip_spaces

    ## Optional match metadata.
    lex_match_metadata

    ## HOME TEAM
    col = current_col
    pos = @ss.pos

    home = @ss.scan(HOME_RE)

    if home && _alpha?(home)
      emit :TEAM, home, col
      skip_spaces
    else
      @ss.pos = pos

      fail!(
        "expected <home team> in match",
        line: @lineno,
        col: col
      )
    end


    ## VS
    col = current_col

    if @ss.scan(VS_RE)
      emit :VS, nil, col
      skip_spaces
    else
      fail!(
        "expected 'v' in match",
        line: @lineno,
        col: col
      )
    end


    ## AWAY TEAM
    col = current_col
    pos = @ss.pos

    away = @ss.scan(AWAY_RE)

    if away && _alpha?(away)
      emit :TEAM, away, col
      skip_spaces
    else
      @ss.pos = pos

      fail!(
        "expected <away team> in match",
        line: @lineno,
        col: col
      )
    end


    ## SCORE
    col = current_col

    if @ss.scan(SCORE_FULL_RE)
      emit :SCORE_FULL, _build_score_full(@ss), col
      skip_spaces

    elsif @ss.scan(SCORE_RE)
      emit :SCORE, _build_score(@ss), col
      skip_spaces
    end


    ## GEO (trailing geography)
    col = current_col

    if @ss.scan(GEO_NAMES_RE)
      emit :GEO, _build_geo(@ss), col
      skip_spaces
    end


    ## STATUS (multiline)
    col = current_col
    status_line = @lineno

    if status = @ss.scan(STATUS_RE)
      emit :STATUS, @ss[:text], col, line: status_line

      ## STATUS_RE can consume multiple physical lines.
      advance_position(status)

      skip_spaces
    end


    ## END OF LOGICAL MATCH
    if at_eol?
      emit :END, nil, current_col
    else
      fail!(
        "unexpected rest #{@ss.rest.inspect} in match",
        line: @lineno,
        col: current_col
      )
    end
  end

end  ## class Lexer
end  ## module Nano