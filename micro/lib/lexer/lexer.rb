
module Micro


class Lexer


  attr_reader :tokens, :errors
  def initialize(txt)
    @txt = txt
  end



def emit(type, value=nil, col=1, line: @lineno)
  @pending << Token.new(type,
                        value: value,
                        line:  line,
                        col:   col)
end



   ## raised while lexing a line; caught in #tokenize
   ##   the whole line becomes one :ERROR token
  class LineError < StandardError
    attr_reader :line, :col
    def initialize( msg, line, col )
      super( msg )
      @line = line
      @col  = col
    end
  end

  def fail!( msg, line:, col: )
    raise LineError.new( msg, line, col )
  end


  def error(msg, line:, col:)
    @errors << Diag.new( msg:  msg,
                         line: line,
                         col:  col )
  end





#####
## helpers

def preproc(txt)
  txt.gsub(/[^\r\n]+/) do |line|
    next line if line.match?(START_COMMENT_RE)

    line.sub(/\#.*\z/) do |comment|
      ' ' * comment.length
    end
  end
end


def current_col
  @ss.charpos - @line_start + 1
end


def skip_spaces
  @ss.skip(SPACES_RE)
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


def advance_position(str)
  return unless str.include?("\n")

  @lineno += str.count("\n")

  last_nl = str.rindex("\n")
  @line_start = @ss.charpos - (str.length - last_nl - 1)
end


def skip_to_eol
  @ss.skip(/[^\r\n]*/)
  scan_newline
end


# def skip_line
#  @ss.skip(/[^\r\n]*/)
#  @ss.scan(/\r?\n/)
# end



def tokenize
  @tokens = []
  @errors = []

  txt = preproc(@txt)

  @ss = StringScanner.new(txt, fixed_anchor: true)

  @lineno = 1
  @line_start = 0

  until @ss.eos?
    @pending = []

    ## peek at current physical line
    line = @ss.check(/[^\r\n]*/).to_s

    ## skip full-line comments
    if line.match?(START_COMMENT_RE)
      skip_to_eol
      next
    end

    begin
      if line.strip.empty?
        emit :BLANK
        skip_to_eol

      elsif line.lstrip.start_with?('=')
        lex_heading(line)
        skip_to_eol

      elsif m = ROUND_DATE_HEADER_RE.match(line)
        emit :ROUND_HEADER, _build_round(m), m.begin(:marker) + 1
        emit :DATE_HEADER, _build_date(m), m.begin(:date) + 1
        skip_to_eol

      elsif (m = ROUND_HEADER_RE.match(line))
        emit :ROUND_HEADER, _build_round(m), m.begin(:marker)+1
        skip_to_eol

      elsif (m = DATE_HEADER_RE.match(line))
        emit :DATE_HEADER, _build_date(m), m.begin(:date)+1
        skip_to_eol


      else
         lex_match

        ## consume remaining physical line ending
        scan_newline
      end

      @tokens.concat(@pending)

    rescue LineError => ex
      error(ex.message, line: ex.line, col: ex.col)

      ## discard partial tokens for this logical match
      @tokens << Token.new(
        :ERROR,
        value: line,
        line: ex.line,
        col: ex.col
      )

      skip_to_eol
    end
  end

  @tokens
end







def lex_heading( line )
   if (m = HEADING_RE.match(line))
          ## note - derive heading level from no of (leading) markers
          ##             e.g. = is 1, == is 2, == is 3, etc.
          heading_level = m[:marker].size
          emit :"H#{heading_level}", m[:text], m.begin(:marker)+1
   else
     pos = line.index('=')
     fail!( "broken heading '#{line[pos..-1]}'", line: @lineno, col: pos+1  )
   end
end





## check if string contains at least one unicode alphabetic character
def _alpha?( str )  str.match?( /\p{L}/ );  end




def lex_match
  has_header = false

  skip_spaces

  ## add hacky round prefix/shortcut
  ##  for now MUST always be followed by date really
  col = current_col
  if @ss.scan( ROUND_PREFIX_RE )
     emit :ROUND_HEADER, _build_round(@ss), col
     skip_spaces
  else
     ## allow/eat-up leading (optional) date header marker
     ##  e.g. - Jan 17 @ Stade Nelson Mandela, Alger
     ##           MC Alger             v USM Alger
      @ss.skip( DATE_HEADER_MARKER_RE )
  end


  ## DATE
  col = current_col
  if @ss.scan(DATE_RE)
    emit :DATE, _build_date(@ss), col
    has_header = true
    skip_spaces
  end

  ## TIME
  col = current_col
  if @ss.scan(TIME_RE)
    emit :TIME, _build_time(@ss, line: @lineno, col: col), col
    has_header = true
    skip_spaces
  end


  ## GEO (leading geography)
  ##
  ## note - only date & time start header
  ##           leading geo on its own must be same line as match block (team v team)
  col = current_col
  if @ss.scan(GEO_NAMES_RE)
    emit :GEO, _build_geo(@ss), col
    skip_spaces
  end

  ## Optional newline between match header and teams
  if has_header && scan_newline
    skip_spaces
  end

  ## HOME TEAM
  col = current_col
  pos = @ss.pos

  home = @ss.scan(HOME_RE)

  if home && _alpha?(home)
    emit :TEAM, home, col
    skip_spaces
  else
    @ss.pos = pos
    fail!("expected <home team> in match",
          line: @lineno,
          col: col)
  end


  ## VS
  col = current_col

  ## check inline match status (e.g. w/o, awd. etc.)
  ##  or inline score
  status = nil
  score  = nil

  if @ss.scan(VS_RE)
    emit :VS, nil, col
    skip_spaces
  elsif status=@ss.scan(INLINE_STATUS_RE)
    emit :INLINE_STATUS, @ss[:text], col
    skip_spaces
  elsif score=@ss.scan(SCORE_RE)
    emit :SCORE, _build_score(@ss), col
    skip_spaces
  else
    fail!("expected 'v' in match",
          line: @lineno,
          col: col)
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
    fail!("expected <away team> in match",
          line: @lineno,
          col: col)
  end

  ## SCORE
  col = current_col

  if score   ## has inline score (check for opt SCORE_FULLER_MORE)
      if @ss.scan(SCORE_FULLER_MORE_RE)
        emit :SCORE_FULLER_MORE, _build_score_fuller_more(@ss), col
        skip_spaces
      end
  elsif status
     ## inline (match) status
     ##   no more score expected!!!
  else
    if @ss.scan(SCORE_FULL_RE)
      emit :SCORE_FULL, _build_score_full(@ss), col
      skip_spaces
    elsif @ss.scan(SCORE_RE)
      emit :SCORE, _build_score(@ss), col
      skip_spaces
    end
  end

  ## GEO (trailing geography)
  col = current_col

  if @ss.scan(GEO_NAMES_RE)
    emit :GEO, _build_geo(@ss), col
    skip_spaces
  end

  ## STATUS (may contain newlines!)
  col = current_col
  status_line = @lineno

  if status = @ss.scan(STATUS_RE)
    emit :STATUS, @ss[:text], col, line: status_line

    ## Update physical line tracking after multiline status.
    advance_position(status)

    skip_spaces
  end

  ## END OF LOGICAL MATCH
  if @ss.check(/\r?\n|\z/)
    emit :END, nil, current_col
  else
    fail!(
      "unexpected rest >#{@ss.check(/[^\r\n]*/)}< in match",
      line: @lineno,
      col: current_col
    )
  end
end




end  ## class Lexer
end  ## module Micro
