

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

class NanoLexer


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

###
## check for headings
##    e.g.  = heading 1
##          == heading 2  etc.
##          =Eurochampionship=
##    note  -  no spaces required (same as in wikipedia!!)
##             same as in wikipedia support six (6) levels
##
##  note - use \A (instead of ^) - \A strictly matches the start of the string.


HEADING_RE = %r{   \A
                           [ ]*  ## ignore leading spaces (if any)
                         (?<marker> ={1,6} )
                           [ ]*
                            (?<text>
                               [^= ]    ## must start with non-space char - why? why not?
                               [^=]*?   ## note - use non-greedy
                            )
                           [ ]*  ## ignore trailing spaces (if any)
                            (?:  =+   ## allow any trailing heading markers
                                [ ]*  ## ignore trailing spaces (if any)
                            )?
                         \z
                       }x


####
#
##  note - use \A (instead of ^) - \A strictly matches the start of the string.
##
##  todo - add support for trailing markers e.g.
##    ▪ Round 1 ▪▪▪▪▪▪▪▪
##
##  check - allow without space (like in heading =Heading 1=) - why? why not?
##    ▪Round 1▪▪▪▪▪▪▪▪

ROUND_HEADER_RE = %r{   \A
                           [ ]*  ## ignore leading spaces (if any)
                         (?<marker>
                               [▪]     ## BLACK SMALL SQUARE e.g. ▪
                          )
                           [ ]+
                            (?<text>
                               ## must start with char (non-space) - why? why not?
                               ###   1st round
                               ##  allow numbers e.g. Group A - 1
                               ##
                               ##  note - CANNOT incl. :| !!!
                               ##   used for markers for defs/definitions
                               [^:|]+?   ## use non-greedy
                            )
                            (?:
                               [ ]+
                               [▪]+
                            )?
                            [ ]*  ## ignore trailing spaces (if any)
                          \z
                       }x


 DATE_RE   =  %r{(?<date>
                   (?<year>\d{4})
                     -
                   (?<month>\d{1,2})
                     -
                   (?<day>\d{1,2})
                 )}x


def _build_date( m )
             m = m.named_captures.transform_keys(&:to_sym)

            date = {}
         ## map month names
         ## note - allow any/upcase JULY/JUL etc. thus ALWAYS downcase for lookup
            date[:y]  = m[:year].to_i(10)  if m[:year]
            ## check - use y too for two-digit year or keep separate - why? why not?
            date[:yy] = m[:yy].to_i(10)    if m[:yy]    ## two digit year (e.g. 25 or 78 etc.)
            date[:m] = m[:month].to_i(10)  if m[:month]
##            date[:m] = MONTH_MAP[ m[:month_name].downcase ]   if m[:month_name]
            date[:d]  = m[:day].to_i(10)   if m[:day]
##            date[:wday] = DAY_MAP[ m[:day_name].downcase ]   if m[:day_name]

            date
end


 DATE_HEADER_RE = %r{ \A
                         [ ]*
                           #{DATE_RE}
                         [ ]*  ## ignore trailing spaces (if any)
                      \z
                      }x


 TIME_RE   =  %r{(?<time>
                    (?<hour>\d{1,2})
                      :
                    (?<minute>\d{2})
                )}x

def _build_time( m )
             m = m.named_captures.transform_keys(&:to_sym)

             time = {}

              hour     = m[:hour].to_i(10)  ## allow 08/07/etc.
              minute   = m[:minute].to_i(10)

              ##   check if 24:00 possible? or only 0:00 (23:59)
              unless (hour   >=0 && hour   <=23) &&
                     (minute >=0 && minute <=59)
                 raise ArgumentError, "parse error - time >#{m[:time]}< out-of-range"
              end

              time[:h] = hour
              time[:m] = minute

              time
end


 SPACES_RE =    %r{ [ ]+ }x



   ## note - check "upstream" that home/away team incl. min one alpha char!
  TEAM_WORD = %r{  [\p{L}0-9.'&/-]+ }x

  ## note - words break on _v_ (VS)
  HOME_RE = %r{ #{TEAM_WORD}
                   (?: [ ] (?! v [ ]+)
                        #{TEAM_WORD}
                   )*
              }x

  ## note - words break on _1-1 (SCORE)
  AWAY_RE =  %r{ #{TEAM_WORD}
                  (?: [ ]  (?! \d+ - \d+)
                        #{TEAM_WORD}
                   )*
              }x



SCORE_BASIC_RE = %r{
                         (?<score1>\d{1,2}) - (?<score2>\d{1,2})
                    }x


def _build_score( m )
                 m = m.named_captures.transform_keys(&:to_sym)

            ##  note - score is "generic"
            ##      might be full-time (ft) or
            ##         after extra-time (aet) or such
            ##         or even undecided/unknown
            ##    thus, use score1/score2 and NOT ft1/ft2
            ##      thus, use (simply an) array e.g. [1,2]
            ##           and NOT hash (table) e.g. { ft: [1,2] } !!!

            score  = [m[:score1].to_i(10),
                      m[:score2].to_i(10)]

           score
end


  # Everything the nano format can say about a result, in one value:
  #   score - the result as reported, e.g. [2, 2]  (the ET result if aet)
  #   aet   - true if after extra time
  #   ft    - full-time score  [h, a] or nil
  #   ht    - half-time score  [h, a] or nil
  #   pen   - penalty shootout [h, a] or nil


 # e.g. p., p, pen, pen., etc.
 P_EN  =  %r{
                pens | pen\.? | p\.?
             }ix

  ## fix - change ET_EN  to AET_EN!!! - why? why not?
  ##   check - allow Aet too - why? why not?
  ##              or A.e.t ??
  # note: make last . optional (e.g a.e.t) allowed too
  ET_EN =   %r{
                 aet | a\.e\.t\.?
              }ix
  # AET_EN = ET_EN

  ## e.g. 2-1 (1-1)
  SCORE__FT_HT__RE = %r{
                (?<ft1>\d{1,2}) - (?<ft2>\d{1,2})
                   [ ]* \( [ ]*
                (?<ht1>\d{1,2}) - (?<ht2>\d{1,2})
                   [ ]* \)
             }ix

##  2-2 aet
##  2-2 aet (1-1, 0-0)
##  2-2 aet (1-1)
##
##  2-2 aet, 5-4 pen
##  2-2 aet (1-1, 0-0), 5-4 pen
##  2-2 aet (1-1), 5-4 pen

SCORE__ET__RE = %r{
                            (?<et1>\d{1,2}) - (?<et2>\d{1,2}) [ ]*  #{ET_EN}
                             (?:
                                 [ ]*
                                 \( (?<ft1>\d{1,2}) - (?<ft2>\d{1,2})
                                     (?: [ ]*,[ ]*
                                         (?<ht1>\d{1,2}) - (?<ht2>\d{1,2})
                                      )?
                                 \)
                             )?
                             (?:
                                  [ ]*,[ ]*
                                  (?<p1>\d{1,2}) - (?<p2>\d{1,2}) [ ]* #{P_EN}
                             )?
                  }ix



SCORE_FULL_RE =  Regexp.union(
  SCORE__ET__RE,
  SCORE__FT_HT__RE
)

def _build_score_full( m )
             m = m.named_captures.transform_keys(&:to_sym)

              score = {}
              score[:p] = [m[:p1].to_i(10),
                           m[:p2].to_i(10)]  if m[:p1] && m[:p2]
              score[:et] = [m[:et1].to_i(10),
                            m[:et2].to_i(10)]  if m[:et1] && m[:et2]
              score[:ft] = [m[:ft1].to_i(10),
                            m[:ft2].to_i(10)]  if m[:ft1] && m[:ft2]
              score[:ht] = [m[:ht1].to_i(10),
                            m[:ht2].to_i(10)]  if m[:ht1] && m[:ht2]

              score
end




  STATUS_RE = %r{
                 \[
                     (?<text> [^\]]*)
                 \]
               }x



   GEO_WORD = %r{  [\p{L}0-9.'&/-]+ }x
  GEO_NAME_RE = %r{ #{GEO_WORD}
                     (?: [ ] #{GEO_WORD}
                     )*
                 }x

  GEO_NAMES_RE = %r{  @ [ ]+
                        (?<text>
                          #{GEO_NAME_RE}
                           (?: [ ]*,[ ]*
                             #{GEO_NAME_RE}
                           )*
                         )
                    }x

def _build_geo( m )
             m = m.named_captures.transform_keys(&:to_sym)

             m[:text].split(',').map {|name| name.strip}
end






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

    col = @ss.pos+1
    if @ss.scan(DATE_RE)
      emit :DATE, _build_date( @ss ), col
      @ss.skip(SPACES_RE)
    end

    col = @ss.pos+1
    if @ss.scan(TIME_RE)
      emit :TIME, _build_time( @ss ), col
      @ss.skip(SPACES_RE)
    end


    col = @ss.pos+1
    if home=@ss.scan(HOME_RE)
      emit :TEAM, home, col
    else
      error( "expected home team in match line", line: @lineno, col: col )
      return
    end

    col = @ss.pos+1
    if @ss.skip( %r{ [ ]+
                       v
                      [ ]+
                  }x )
      emit :VS, nil, col
    else
       error( "expected '_v_' in match line", line: @lineno, col: col )
       return
    end

    col = @ss.pos+1
    if away=@ss.scan(AWAY_RE)
      emit :TEAM, away, col
      @ss.skip(SPACES_RE)
    else
      error( "expected away team in match line", line: @lineno, col: col )
      return
    end



    col = @ss.pos+1
    if @ss.scan(SCORE_FULL_RE)
        emit :SCORE_FULL, _build_score_full(@ss), col
        @ss.skip(SPACES_RE)
    elsif @ss.scan(SCORE_BASIC_RE)
        emit :SCORE, _build_score(@ss), col
        @ss.skip(SPACES_RE)
    end

    col = @ss.pos+1
    if @ss.scan(GEO_NAMES_RE)
        emit :GEO, _build_geo(@ss), col
        @ss.skip(SPACES_RE)
    end

    col = @ss.pos+1
    if @ss.scan(STATUS_RE)
        emit :STATUS, @ss[:text], col
        @ss.skip(SPACES_RE)
    end


    if @ss.eos?
       emit :END, nil, @ss.pos+1
    else
        error( "unexpected rest #{@ss.rest.inspect} in match line", line: @lineno, col: @ss.pos+1 )
    end
  end


end  ## class NanoLexer
