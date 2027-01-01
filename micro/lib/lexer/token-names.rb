module Micro
class Lexer


  ## note - check "upstream" that home/away team incl. min one alpha char!
  ##
  ##  note - exclude double dash e.g. --  using negative lookahead (inside repeat)
  ##      e.g.  hello--world
  ##             Matchday--
  ## was - WORD = %r{  [\p{L}0-9.'&/-]+ }x
  ##
  ##  ## note - default is alphanum word (may be or incl. numbers)

  WORD = %r{
                (?:
                     (?!--)
                   [\p{L}0-9.'&/-]
                )+
            }x    ## note - default is alphanum word (may be or incl. numbers)


## note - keep paren codes & words out-of-word for now
##           e.g. (AUT)
##                (Miami Gardens)

## e.g. (AUT) or (Aut)
##   note - must start with uppercase (unicode) letter
##     todo - allow follow-up digits e.g. (U21) or (D2) or ?? - why? why not?
##   or alternate syntax e.g.  Rapid, AUT or Rapid | AUT or??
PAREN_CODE =  %r{  \(
                         \p{Lu} [\p{L}0-9]*
                      \)
                  }x
##
## or use word or simply [^()\n] or such that eats up (almost) everything?
PAREN_NAME  =   %r{   \(
                             #{WORD}
                             (?: [ ] #{WORD} )*
                          \)
                      }x




##
##  TEAM (TEAM_NAME)
##    e.g.   Arsenal
##           FC Barcelona
##           1. FC Köln
##           Schalke 04
##           etc.

##  LOOKAHEAD
##    must be followed by space for now
##     maybe add  [] or @ later  ( e.g  Barcelona@Camp Nou, Barcelona[cancelled] etc.)
TEAM_LOOKAHEAD = '(?= [ ]|$)'



  ##
  ## todo/fix - merge HOME_RE and AWAY_RE into on TEAM_RE - why? why not?



  ##  special rules
  ##   - CANNOT start with dash (-)   e.g. - or -a etc.
  ##                  or   dot (.)    e.g. . or .a
  ##
  ## note - words break on _v_ or _-_ (VS)
  ##                        _1-1 (SCORE/SCORE_FULL)
  ##   note - protect for inline (match) status
  HOME_RE = %r{(?<team>
                  (?! [.-])
                  #{WORD}
                   ([ ]  (?!   (   vs\.?|v
                                    | -
                                    | w/o
                                    | awd\.?
                                   )
                                   [ ]+
                                | \d+ - \d+)
                        #{WORD}
                   )*
                   ( [ ] #{PAREN_CODE})?
                 #{TEAM_LOOKAHEAD}
              )}x

  ## note - words break on  _-_ (??)
  ##                        _1-1 (SCORE/SCORE_FULL)
  AWAY_RE =  %r{(?<team>
                 (?! [.-])
                  #{WORD}
                  ([ ]  (?!   - [ ]+
                               | \d+ - \d+)
                        #{WORD}
                   )*
                   ( [ ] #{PAREN_CODE})?
                 #{TEAM_LOOKAHEAD}
              )}x


## - [ ] add a _build_time() helper here - why? why not?



##
##  GEO  (GEO_NAME)
  GEO_LOOKAHEAD = '(?= [ ]|$)'

  GEO_NAME_RE = %r{ #{WORD}
                     (?:  [ ] (?:   #{WORD}
                                  | #{PAREN_NAME}
                               )
                     )*
                 }x

  GEO_NAMES_RE = %r{  @ [ ]+
                        (?<text>
                          #{GEO_NAME_RE}
                           (?: [ ]*,[ ]*
                             #{GEO_NAME_RE}
                           )*
                         )
                       #{GEO_LOOKAHEAD}
                    }x

def _build_geo( m )
             m = m.named_captures.transform_keys(&:to_sym)

             m[:text].split(',').map {|name| name.strip}
end



##########
##  round (names)
##    e.g.
##    note - exclude -- e.g.   -- Matchday 1 --

 ROUND_NAME_RE = %r{ #{WORD}
                     (?: [ ] #{WORD}
                     )*
                 }x

  ROUND_NAMES_RE = %r{  (?<text>
                          #{ROUND_NAME_RE}
                           (?: [ ]*,[ ]*
                             #{ROUND_NAME_RE}
                           )*
                         )
                    }x

def _build_round( m )
             m = m.named_captures.transform_keys(&:to_sym)

             m[:text].split(',').map {|name| name.strip}
end


end # class Lexer
end # module Micro
