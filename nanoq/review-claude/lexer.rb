# Lexer for the Nano Football.TXT format
#
# Line oriented. The first non-blank character of a line decides what it is:
#
#   #            comment       (at line start; or " # ..." / " ## ..." at the end of a line)
#   =  ..  ======  heading     (1-6 levels, e.g.  = Title =  or  =Title=  or  == Title)
#   ▪            round header  (e.g.  ▪ Round 1 ▪▪▪   or  ▪Round 1)
#   YYYY-MM-DD   date header   (only if nothing else follows)
#   otherwise    match line
#
# Match line:
#
#   DATE? TIME? TEAM v TEAM  SCORE?  @ GEO?  [STATUS]?
#
# Tokens (value in brackets):
#
#   :BLANK                                  empty / whitespace-only line
#   :H1 .. :H6              [text]          heading
#   :ROUND_HEADER           [text]
#   :DATE_HEADER            [{y:, m:, d:}]  stand-alone date line
#
#   match line:
#   :DATE                   [{y:, m:, d:}]
#   :TIME                   [{h:, m:}]
#   :TEAM                   [name]          (twice: home, away)
#   :VS
#   :SCORE                  [{ft:, ht:, et:, p:}]   any subset; each is [home, away]
#   :GEO                    [["Camp Nou", "Barcelona"]]
#   :STATUS                 [text]
#   :END                                    closes every *successfully* lexed match line
#
#   :ERROR                  [raw line]      a line that could not be lexed - it replaces
#                                           ALL tokens of that line (never a half-lexed
#                                           line in the stream); details are in #errors
#
# Score forms (N-N, en dash allowed too):
#
#   2-1                          ft
#   2-1 (1-0)                    ft, ht                     (single pair in parens = half-time)
#   2-2 aet                      et
#   2-2 aet (1-1)                et, ft
#   2-2 aet (1-1, 0-0)           et, ft, ht                 (with aet: pair 1 = ft, pair 2 = ht)
#   ..., 5-4 pen                 + p   (after any of the above, or after a plain score:  1-1, 3-4 pen)
#   3-4 pen                      p only (shoot-out result only)
#
# Columns are 1-based CHARACTER (not byte) offsets; a tab counts as one column.
#
# Not in the spec (so not lexed): time zones, weekday names, "vs"/"-" as separators.
# They are easy to add: VS_RE, TIME_RE, DATE_RE.

require 'strscan'


class NanoLexer

  Token = Struct.new( :type, :value, :line, :col, keyword_init: true ) do
    def to_s
      value.nil? ? type.to_s : "#{type}(#{value.inspect})"
    end
  end

  Diag = Struct.new( :msg, :line, :col, keyword_init: true ) do
    def to_s
      "line #{line}, col #{col}: #{msg}"
    end
  end

  ## raised while lexing a line; caught in #tokenize - the whole line becomes one :ERROR token
  class LineError < StandardError
    attr_reader :col
    def initialize( msg, col )
      super( msg )
      @col = col
    end
  end


  ###################################################
  ## comments
  ##   - a line starting with # (after optional indent) is a comment - whatever follows
  ##   - inline: whitespace + # + (space | # | end-of-line)
  ##       so "= Group #1 =" and "Team #1" are NOT cut, but "... 2-1  # note" and "... ## note" are

  COMMENT_LINE_RE   = /\A[ \t]*\#/
  COMMENT_INLINE_RE = /[ \t]+\#(?=[ \t#]|\z).*\z/


  ###################################################
  ## headings   =Title=  == Title ==  ...  (6 levels, no space required - same as wikipedia)

  HEADING_RE = %r{ \A
                     [ \t]*
                   (?<marker> ={1,6} )
                     [ \t]*
                   (?<text>
                      [^=\s]        ## must start with a non-space, non-= char
                      [^=]*?        ## non-greedy
                   )
                     [ \t]*
                   (?: =+ [ \t]* )? ## optional trailing markers
                   \z
                 }x

  ## ▪ Round 1 ▪▪▪   (space after the marker is optional)
  ##   text CANNOT incl. : or |  - reserved for definitions
  ROUND_HEADER_RE = %r{ \A
                          [ \t]*
                        (?<marker> ▪ )
                          [ \t]*
                        (?<text> [^:|▪]* [^:|▪ \t] )
                          [ \t]*
                        (?: ▪+ [ \t]* )?
                        \z
                      }x


  ###################################################
  ## dates and times

  ## note - lookahead: must be followed by space or end-of-line (no "2025-08-155" or "20:455")
  DATE_RE = %r{ (?<date>
                  (?<year>\d{4}) - (?<month>\d{1,2}) - (?<day>\d{1,2})
                )
                (?= [ \t] | \z )
              }x

  DATE_HEADER_RE = %r{ \A [ \t]* #{DATE_RE} [ \t]* \z }x

  TIME_RE = %r{ (?<hour>\d{1,2}) : (?<minute>\d{2}) (?= [ \t] | \z ) }x


  ###################################################
  ## teams and places

  WS_RE   = /[ \t]+/

  ## note - letters (incl. combining marks), digits and  . ' ’ & / ( ) -
  ##        a team name must also incl. at least one letter (checked separately)
  NAME_WORD = %r{ [\p{L}\p{M}\p{N}.'’&/()-]+ }x

  VS_RE   = /v(?=[ \t])/

  ## words break on _v_ (VS)
  HOME_RE = %r{ #{NAME_WORD}
                  (?: [ \t]+ (?! v [ \t] ) #{NAME_WORD} )*
              }x

  ## words break on a score  e.g.  2-1  or  (1-0)
  AWAY_RE = %r{ #{NAME_WORD}
                  (?: [ \t]+ (?! \(? \d{1,3} [-–] \d{1,3} (?!\d) ) #{NAME_WORD} )*
              }x

  GEO_NAME_RE = %r{ #{NAME_WORD} (?: [ \t]+ #{NAME_WORD} )* }x
  GEO_RE      = %r{ @ [ \t]+
                    (?<text> #{GEO_NAME_RE} (?: [ \t]* , [ \t]* #{GEO_NAME_RE} )* )
                  }x

  STATUS_RE = %r{ \[ (?<text> [^\]]* ) \] }x


  ###################################################
  ## scores  (see header)

  SCORE_RE      = %r{ (?<a>\d{1,3}) [-–] (?<b>\d{1,3}) (?!\d) }x

  AET_RE        = %r{ [ \t]* (?: aet | a\.e\.t\.? ) (?!\p{L}) }xi

  ## (1-1)          - half-time, if no aet
  PAREN_HT_RE   = %r{ [ \t]* \( [ \t]* (?<a>\d{1,3}) [-–] (?<b>\d{1,3}) [ \t]* \) }x

  ## (1-1) or (1-1, 0-0)  - full-time and optional half-time, after aet
  PAREN_FT_RE   = %r{ [ \t]* \( [ \t]* (?<a>\d{1,3}) [-–] (?<b>\d{1,3})
                        (?: [ \t]* , [ \t]* (?<c>\d{1,3}) [-–] (?<d>\d{1,3}) )?
                      [ \t]* \)
                    }x

  PEN_WORD      = %r{ (?: pens | pen\.? | p\.? ) (?!\p{L}) }xi

  PEN_ONLY_RE   = %r{ [ \t]* #{PEN_WORD} }x
  PEN_TAIL_RE   = %r{ [ \t]* , [ \t]* (?<a>\d{1,3}) [-–] (?<b>\d{1,3}) (?!\d) [ \t]* #{PEN_WORD} }x



  attr_reader :tokens, :errors

  def initialize( txt )
    @txt    = txt
    @tokens = []
    @errors = []
  end


  def tokenize
    @tokens = []
    @errors = []

    each_line do |raw, lineno|
      @lineno  = lineno
      @pending = []

      begin
        lex_line( raw )
        @tokens.concat( @pending )
      rescue LineError => ex
        ## all-or-nothing - one :ERROR token instead of the (partial) tokens of the line
        @errors << Diag.new( msg: ex.message, line: lineno, col: ex.col )
        @tokens << Token.new( type: :ERROR, value: raw.rstrip, line: lineno, col: ex.col )
      end
    end

    @tokens
  end


  private

  def each_line
    txt = @txt.dup
    txt.force_encoding( Encoding::UTF_8 )  if txt.encoding == Encoding::BINARY
    txt = txt.delete_prefix( "\uFEFF" )     ## byte order mark (BOM)
    txt = txt.scrub                         ## invalid bytes => U+FFFD (fails lexing of that line later)

    txt.each_line.with_index( 1 ) { |raw, lineno| yield raw, lineno }
  end


  def emit( type, value, col )
    @pending << Token.new( type: type, value: value, line: @lineno, col: col )
  end

  def fail!( msg, col )
    raise LineError.new( msg, col )
  end


  def lex_line( raw )
    ## note - KEEP leading spaces (for indent and column numbers) - strip trailing only
    ##        (non-breaking spaces from copy & paste count as spaces)
    line = raw.tr( "\u00A0", ' ' ).rstrip

    return  if line.match?( COMMENT_LINE_RE )            ## comment lines are skipped (no token)

    line = line.sub( COMMENT_INLINE_RE, '' )

    if line.empty?
      emit :BLANK, nil, 1
      return
    end

    first = line.lstrip[0]

    if first == '='
      lex_heading( line )
    elsif first == '▪'
      lex_round_header( line )
    elsif (m = DATE_HEADER_RE.match( line ))
      emit :DATE_HEADER, build_date( m ), m.begin(:date)+1
    else
      lex_match( line )
    end
  end


  def lex_heading( line )
    m = HEADING_RE.match( line )
    fail!( "malformed heading - expected e.g. '= Title =' (max. 6 levels)", line.index('=')+1 )  unless m

    emit :"H#{m[:marker].size}", m[:text], m.begin(:marker)+1
  end


  def lex_round_header( line )
    m = ROUND_HEADER_RE.match( line )
    fail!( "malformed round header - expected e.g. '▪ Round 1' (no : or | allowed)", line.index('▪')+1 )  unless m

    emit :ROUND_HEADER, m[:text], m.begin(:marker)+1
  end


  def lex_match( line )
    ss = StringScanner.new( line )
    ss.skip( WS_RE )

    col = ss.charpos+1
    if ss.scan( DATE_RE )
      emit :DATE, build_date( ss ), col
      ss.skip( WS_RE )
    end

    col = ss.charpos+1
    if ss.scan( TIME_RE )
      hour, minute = ss[:hour].to_i, ss[:minute].to_i
      fail!( "time out of range", col )  unless hour <= 23 && minute <= 59

      emit :TIME, { h: hour, m: minute }, col
      ss.skip( WS_RE )
    end

    ## home team
    col  = ss.charpos+1
    home = ss.scan( HOME_RE )
    fail!( "expected home team in match line", col )  unless home
    emit :TEAM, build_team( home, col ), col

    ## _v_
    ss.skip( WS_RE )
    col = ss.charpos+1
    fail!( "expected 'v' between the teams in match line", col )  unless ss.scan( VS_RE )
    emit :VS, nil, col
    ss.skip( WS_RE )

    ## away team
    col  = ss.charpos+1
    away = ss.scan( AWAY_RE )
    fail!( "expected away team in match line", col )  unless away
    emit :TEAM, build_team( away, col ), col
    ss.skip( WS_RE )

    ## optional score
    col   = ss.charpos+1
    score = scan_score( ss )
    if score
      emit :SCORE, score, col
      ss.skip( WS_RE )
    end

    ## optional geo (@ venue, city)
    col = ss.charpos+1
    if ss.scan( GEO_RE )
      emit :GEO, ss[:text].split(',').map { |name| squeeze( name ) }, col
      ss.skip( WS_RE )
    end

    ## optional status [postponed]
    col = ss.charpos+1
    if ss.scan( STATUS_RE )
      text = ss[:text].strip
      fail!( "empty status []", col )  if text.empty?
      emit :STATUS, text, col
      ss.skip( WS_RE )
    end

    fail!( "unexpected #{ss.rest.inspect} in match line", ss.charpos+1 )  unless ss.eos?

    emit :END, nil, ss.charpos+1
  end


  ## returns a hash with any of  ft, ht, et, p  (each [home, away])  or nil if no score
  def scan_score( ss )
    return nil  unless ss.scan( SCORE_RE )

    base  = pair( ss[:a], ss[:b] )
    score = {}

    if ss.scan( AET_RE )                       ## 2-2 aet ...
      score[:et] = base
      if ss.scan( PAREN_FT_RE )                ##   (1-1) or (1-1, 0-0)
        score[:ft] = pair( ss[:a], ss[:b] )
        score[:ht] = pair( ss[:c], ss[:d] )  if ss[:c]
      end
    elsif ss.scan( PEN_ONLY_RE )               ## 3-4 pen   (shoot-out result only)
      return { p: base }
    else
      score[:ft] = base
      score[:ht] = pair( ss[:a], ss[:b] )  if ss.scan( PAREN_HT_RE )    ## 2-1 (1-0)
    end

    score[:p] = pair( ss[:a], ss[:b] )  if ss.scan( PEN_TAIL_RE )       ## ..., 5-4 pen

    score
  end


  def pair( a, b )
    [a.to_i(10), b.to_i(10)]
  end

  ## src is a MatchData or a StringScanner - both support [:name]
  def build_date( src )
    { y: src[:year].to_i(10), m: src[:month].to_i(10), d: src[:day].to_i(10) }
  end

  def build_team( name, col )
    fail!( "team name must include a letter (#{name.inspect})", col )  unless name.match?( /\p{L}/ )
    squeeze( name )
  end

  def squeeze( str )
    str.strip.gsub( /[ \t]+/, ' ' )
  end

end  ## class NanoLexer