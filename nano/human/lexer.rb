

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
#   :SCORE_FULL    Score struct - the *whole* score (result, aet, FT, HT, pen)
#   :STATUS   text
#   :GEO  ["Camp Nou", "Barcelona"]
#   :END





require 'strscan'

class NanoLexer
  Token = Struct.new(:type, :value, :line, :col) do
    def to_s
      value.nil? ? type.to_s : "#{type}(#{value.inspect})"
    end
  end


 def initialize(txt)
    @txt = txt
  end

  def emit(type, value = nil)
    @tokens << Token.new(type, value, @lineno, nil)  ## @ss.pos + 1)
  end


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
                         (?<heading_marker> ={1,6} )
                           [ ]*
                            (?<heading>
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
                         (?<round_marker>
                               [▪]{1,3}     ## BLACK SMALL SQUARE e.g. ▪,▪▪,▪▪▪
                          )
                           [ ]+
                            (?<round>
                               ## must start with letter - why? why not?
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


 DATE_RE   =  %r{ \d{4}-\d{2}-\d{2} }x

 DATE_HEADER_RE = %r{ \A
                         [ ]*
                          (?<date> #{DATE_RE} )
                         [ ]*  ## ignore trailing spaces (if any)
                      \z
                      }x

 TIME_RE   =  %r{ \d{1,2}:\d{2} }x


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


SCORE_BASIC_RE = %r{  \d{1,2}-\d{1,2}
                    }x


  # Everything the nano format can say about a result, in one value:
  #   score - the result as reported, e.g. [2, 2]  (the ET result if aet)
  #   aet   - true if after extra time
  #   ft    - full-time score  [h, a] or nil
  #   ht    - half-time score  [h, a] or nil
  #   pen   - penalty shootout [h, a] or nil
  ## Score = Struct.new(:score, :aet, :ft, :ht, :pen, keyword_init: true)
  ##
  ## TODO - add build_score (struct from regex match)


##
##  2-2 aet (1-1, 0-0), 5-4 pen
SCORE_FULL_RE = %r{    (
                            \d{1,2}-\d{1,2} [ ]* \( \d{1,2}-\d{1,2}  \)
                       )
                       |
                       (
                            \d{1,2}-\d{1,2} [ ]*  aet
                             (?:
                                 [ ]*
                                 \( \d{1,2}-\d{1,2}
                                     (?:[ ]*,[ ]* \d{1,2}-\d{1,2})?
                                 \)
                             )?
                             (?:
                                  [ ]*,[ ]* \d{1,2}-\d{1,2} [ ]*  pen
                             )?
                       )

                  }x


  STATUS_RE = %r{
                 \[
                    [^\]]*
                 \]
               }x



   GEO_WORD = %r{  [\p{L}0-9.'&/-]+ }x
  GEO_NAME_RE = %r{ #{GEO_WORD}
                     (?: [ ] #{GEO_WORD}
                     )*
                 }x

  GEO_NAMES_RE = %r{  @ [ ]+
                        #{GEO_NAME_RE}
                       (?: [ ]*,[ ]*
                          #{GEO_NAME_RE}
                        )*
                    }x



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


        ######
        ### special case for empty line (aka BLANK)
        if line.empty?
           emit :BLANK
        elsif (m = HEADING_RE.match(line))
           ## note - derive heading level from no of (leading) markers
           ##             e.g. = is 1, == is 2, == is 3, etc.
           heading_level = m[:heading_marker].size
           emit :"H#{heading_level}", m[:heading]
        elsif (m = ROUND_HEADER_RE.match(line))
           round_level = m[:round_marker].size
           ## use R1, R2, R3 - why? why not?
           emit :ROUND_HEADER, m[:round]
       elsif (m = DATE_HEADER_RE.match(line))  # stand-alone date header/line
           emit :DATE_HEADER, m[:date]
        else
            lex_match( line )
        end
    end


    @tokens
end



def lex_match( line )

    @ss = StringScanner.new(line)

    @ss.skip(SPACES_RE)

    if @ss.check(DATE_RE)
      emit :DATE, @ss.scan(DATE_RE)
      @ss.skip(SPACES_RE)
    end

    if @ss.check(TIME_RE)
      emit :TIME, @ss.scan(TIME_RE)
      @ss.skip(SPACES_RE)
    end

    home = @ss.scan(HOME_RE) or error("expected home team in match line")
    emit :TEAM, home
    @ss.skip(SPACES_RE)

    @ss.skip( /v/ ) or error("expected 'v' in match line")
    emit :VS
    @ss.skip(SPACES_RE)

    away = @ss.scan(AWAY_RE) or error("expected away team in match line")
    emit :TEAM, away
    @ss.skip(SPACES_RE)



    if score = @ss.scan(SCORE_FULL_RE)
        emit :SCORE_FULL, score
        @ss.skip(SPACES_RE)
    elsif score = @ss.scan(SCORE_BASIC_RE)
        emit :SCORE, score
        @ss.skip(SPACES_RE)
    end

    if geo = @ss.scan(GEO_NAMES_RE)
        emit :GEO, geo
        @ss.skip(SPACES_RE)
    end

    if status = @ss.scan(STATUS_RE)
        emit :STATUS, status
        @ss.skip(SPACES_RE)
    end

    if @ss.eos?
       emit :END
    else
        error("unexpected rest #{@ss.rest.inspect} in match line")
    end
  end



  class Error < StandardError; end

  def error(msg)
    raise Error, "line #{@lineno}, col #{@ss.pos + 1}: #{msg} in #{@ss.string.inspect}"
  end




end  ## class NanoLexer
