
module Nano


class Lexer


  class Token
    attr_reader :type, :value, :line, :col
    def initialize( type,
                      value: nil, line: nil, col: nil )
        @type  = type
        @value = value
        @line  = line
        @col   = col
    end

    def to_s
      ## e.g.
      ##       BLANK
      ##       VS
      ##     -or-
      ##       H1("World Cup")
      ##       ROUND_HEADER("Final")
      ##       TEAM("Spain")
      ##       DATE_HEADER({:m=>7, :d=>19, :wday=>7})
      ##       TIME({:h=>15, :m=>0})
      ##       SCORE_FULL({:et=>[1, 0], :ft=>[0, 0], :ht=>[0, 0]})
      ##       GEO(["New York/New Jersey"])
      ##         etc.

      value.nil? ?  type.to_s : "#{type}(#{value.inspect})"
    end
  end  # class Token







 def initialize(txt)
    @txt = txt
  end


  def emit(type, value=nil, col=1)
    @pending << Token.new(type,
                           value: value,
                           line:  @lineno,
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



 attr_reader :tokens, :errors

def tokenize
    @tokens = []
    @errors = []   ## keep a list of errors - why? why not?

    @txt.each_line.with_index(1) do |line,lineno|
        @lineno  = lineno
        @pending = []

        ## note - KEEP leading spaces for indent
        ##         use rstrip (NOT left/leading & right/trainling strip) only!!
        ## note -   remove/strip trailing newline (and optional spaces)!!!
        ##          trailing whitespace may incl. \n or \r\n!!!
        line = line.rstrip


        ###  skip comments
        ##     note - do NOT count as BLANK lines (tokens)!
        next  if line.match?( START_COMMENT_RE )


        begin
          ##  strip (inline) end-of-line comments (from line)
          line = line.sub(  INLINE_COMMENT_RE, '' )


          first = line.lstrip[0]


          if line.empty?
             emit :BLANK      # special case for empty line (aka BLANK)
          elsif first == '='
             lex_heading( line )
          elsif (m = ROUND_HEADER_RE.match(line))
             round_level = m[:marker].size
             ## use R1, R2, R3 later when supporting levels - why? why not?
             emit :ROUND_HEADER, m[:text], m.begin(:marker)+1
          elsif (m = DATE_HEADER_RE.match(line))  # stand-alone date header/line
             emit :DATE_HEADER, _build_date(m), m.begin(:date)+1
          else
              ## (otherwise) always assume match line for now
              lex_match( line )
          end

          @tokens.concat( @pending )
       rescue LineError => ex
          ## note - all-or-nothing - add one :ERROR token only
          ##            instead of the (partial) tokens of the line
          error( ex.message, line: ex.line, col: ex.col )
          @tokens << Token.new( :ERROR,
                                  value: line,   ## note - pass along line
                                  line: ex.line, col: ex.col )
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


## todo/check - use/rename to require_whitespace ??
##   fix - do NOT use; use whitespace lookahead in (token) regex
## def match_whitespace_xxx   ## eat-up/consume required whitespace; report error if none
##    col = @ss.charpos+1
##
##    ## fix - use REQUIRED_SPACE_RE    MUST incl.  $ (END_OF_LINE)
##    unless @ss.scan(SPACES_RE)
##       error( "expected space btw tokens in match line", line: @lineno, col: col )
##    end
## end



def lex_match( line )
    ##  note - requires fixed_anchor: true (for making lookbehinds possible)
    @ss = StringScanner.new(line, fixed_anchor: true)

    @ss.skip(SPACES_RE)

    col = @ss.charpos+1
    if @ss.scan(DATE_RE)
      emit :DATE, _build_date( @ss ), col
      @ss.skip(SPACES_RE)
    end

    col = @ss.charpos+1
    if @ss.scan(TIME_RE)
      emit :TIME, _build_time( @ss, line: @lineno, col: col ), col
      @ss.skip(SPACES_RE)
    end


    col = @ss.charpos+1; pos = @ss.pos
    home=@ss.scan(HOME_RE)
    if home && _alpha?(home)
      emit :TEAM, home, col
      @ss.skip(SPACES_RE)
    else
      @ss.pos = pos     # note - reset scan position
      fail!( "expected <home team> in match line", line: @lineno, col: col )
    end


    col = @ss.charpos+1
    if @ss.scan(VS_RE)
      ##  keep v or - as value - why? why not?
      emit :VS, nil, col
      @ss.skip(SPACES_RE)
    else
       fail!( "expected 'v' in match line", line: @lineno, col: col )
    end


    col = @ss.charpos+1; pos = @ss.pos
    away=@ss.scan(AWAY_RE)
    if away && _alpha?(away)
      emit :TEAM, away, col
      @ss.skip(SPACES_RE)
    else
      @ss.pos = pos     # note - reset scan position
      fail!( "expected <away team> in match line", line: @lineno, col: col )
    end


    col = @ss.charpos+1
    if @ss.scan(SCORE_FULL_RE)
        emit :SCORE_FULL, _build_score_full(@ss), col
        @ss.skip(SPACES_RE)
    elsif @ss.scan(SCORE_RE)
        emit :SCORE, _build_score(@ss), col
        @ss.skip(SPACES_RE)
    end


    col = @ss.charpos+1
    if @ss.scan(GEO_NAMES_RE)
        emit :GEO, _build_geo(@ss), col
        @ss.skip(SPACES_RE)
    end

    col = @ss.charpos+1
    if @ss.scan(STATUS_RE)
        emit :STATUS, @ss[:text], col
        @ss.skip(SPACES_RE)
    end


    if @ss.eos?
       emit :END, nil, @ss.charpos+1
    else
       fail!( "unexpected rest #{@ss.rest.inspect} in match line", line: @lineno, col: @ss.charpos+1 )
    end
end



end  ## class Lexer
end  ## module Nano
