##  FIX/TODO
## - [ ]  use charpos for StringScanner!!
#  - [ ]  use ERROR token or always issue END token for match line!!




# Lexer for the Nano Football.TXT format
# spec: https://openfootball.github.io/spec/nano/
#
# Line oriented. The first characters of a line decide what kind of line it is:
#   #            comment - at line start or after whitespace; stripped up front
#   = / == / === heading
#   ▪            round
#   YYYY-MM-DD   stand-alone date (only if nothing else follows)
#   otherwise    match line:  date? time? home " v " away score?  geo? status?
#
# Token types:
#   :HEADING  [level, text]  e.g. H1,H2, etc.
#   :ROUND_HEADER  text
#   :DATE_HEADER  date
#
#   match line tokens:
#   :DATE  "2025-08-15"
#   :TIME     "20:00"
#   :TEAM   name
#   :VS
#   :SCORE
#   :SCORE_FULL    Score struct - the *whole* score (ET, FT, HT, PEN)
#   :STATUS   text
#   :GEO  ["Camp Nou", "Barcelona"]
#   :END





require 'strscan'

require_relative 'token'
require_relative 'token-score'




module Nano





class Lexer


  Token = Struct.new(:type,
                     :value,
                     :line,
                     :col,
                     keyword_init: true ) do
    def to_s
      value.nil? ? type.to_s : "#{type}(#{value.inspect})"
    end
  end


  Diag = Struct.new(:msg,
                    :line,
                    :col,
                    keyword_init: true ) do
    def to_s
      "line #{line}, col #{col}: #{msg}"
    end
  end



 def initialize(txt)
    @txt = txt
  end


  def emit(type, value=nil, col=1)
    @tokens << Token.new(type:  type,
                         value: value,
                         line:  @lineno,
                         col:   col)
  end

  def error(msg, line:, col:)
    @errors << Diag.new( msg:  msg,
                         line: line,
                         col:  col )
  end


=begin
  class Error < StandardError; end

def error(msg)
    raise Error, "line #{@lineno}, col #{@ss.pos + 1}: #{msg} in #{@ss.string.inspect}"
  end
=end



 attr_reader :tokens, :errors

def tokenize
    @tokens = []
    @errors = []   ## keep a list of errors - why? why not?

    @txt.each_line.with_index(1) do |line,lineno|
        @lineno = lineno

        ## note - KEEP leading spaces for indent
        ##         use rstrip (NOT left/leading & right/trainling strip) only!!
        ## note -   remove/strip trailing newline (and optional spaces)!!!
        ##          trailing whitespace may incl. \n or \r\n!!!
        line = line.rstrip


        ###  skip comments
        ##      todo/check - change to blank line
        ##                     to keep lineno (closer to orginal) - why? why not?
        next  if line.match?(/\A  [ ]* ## optional leading space(s)
                                   \#
                                    /x )

        ##  strip (inline) end-of-line comments (from line)
        ##    check/discuss: make - inline comment require trailing space
        ##                      e.g.   #1 vs # 1   - why? why not?
        line = line.sub( /   [ ]*      ## (eat-up) optional leading space(s) too - why? why not?
                              \#{1,}.*?
                             \z
                            /x, '' )


        if line.empty?
           emit :BLANK      # special case for empty line (aka BLANK)
        elsif (m = HEADING_RE.match(line))
           ## note - derive heading level from no of (leading) markers
           ##             e.g. = is 1, == is 2, == is 3, etc.
           heading_level = m[:marker].size
           emit :"H#{heading_level}", m[:text], m.begin(:marker)+1
        elsif (m = ROUND_HEADER_RE.match(line))
           round_level = m[:marker].size
           ## use R1, R2, R3 later when supporting levels - why? why not?
           emit :ROUND_HEADER, m[:text], m.begin(:marker)+1
       elsif (m = DATE_HEADER_RE.match(line))  # stand-alone date header/line
           emit :DATE_HEADER, _build_date(m), m.begin(:date)+1
        else
            lex_match( line )
        end
    end


    @tokens
end



def lex_match( line )

    @ss = StringScanner.new(line)

    @ss.skip(SPACES_RE)

    col = @ss.charpos+1
    if @ss.scan(DATE_RE)
      emit :DATE, _build_date( @ss ), col
      @ss.skip(SPACES_RE)
    end

    col = @ss.charpos+1
    if @ss.scan(TIME_RE)
      emit :TIME, _build_time( @ss ), col
      @ss.skip(SPACES_RE)
    end


    col = @ss.charpos+1
    if home=@ss.scan(HOME_RE)
      emit :TEAM, home, col
    else
      error( "expected home team in match line", line: @lineno, col: col )
      return
    end

    col = @ss.charpos+1
    if @ss.skip( %r{ [ ]+
                       v
                      [ ]+
                  }x )
      emit :VS, nil, col
    else
       error( "expected '_v_' in match line", line: @lineno, col: col )
       return
    end

    col = @ss.charpos+1
    if away=@ss.scan(AWAY_RE)
      emit :TEAM, away, col
      @ss.skip(SPACES_RE)
    else
      error( "expected away team in match line", line: @lineno, col: col )
      return
    end



    col = @ss.charpos+1
    if @ss.scan(SCORE_FULL_RE)
        emit :SCORE_FULL, _build_score_full(@ss), col
        @ss.skip(SPACES_RE)
    elsif @ss.scan(SCORE_BASIC_RE)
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
        error( "unexpected rest #{@ss.rest.inspect} in match line", line: @lineno, col: @ss.charpos+1 )
    end
  end


end  ## class Lexer
end  ## module Nano
