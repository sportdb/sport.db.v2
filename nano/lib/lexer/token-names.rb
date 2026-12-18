module Nano
class Lexer

##
##  TEAM (TEAM_NAME)
##    e.g.   Arsenal
##           FC Barcelona
##           1. FC Köln
##           Schalke 04
##           etc.


   ## note - check "upstream" that home/away team incl. min one alpha char!
  WORD = %r{  [\p{L}0-9.'&/-]+ }x    ## note - default is alphanum word (may be or incl. numbers)

  ## note - words break on _v_ or _-_ (VS)
 ##                        _1-1 (SCORE/SCORE_FULL)
  HOME_RE = %r{ #{WORD}
                   (?: [ ]  (?!   (?: vs\.?|v|-) [ ]+
                                | \d+ - \d+)
                        #{WORD}
                   )*
              }x

  ## note - words break on  _-_ (??)
  ##                        _1-1 (SCORE/SCORE_FULL)
  AWAY_RE =  %r{ #{WORD}
                  (?: [ ]  (?!   - [ ]+
                               | \d+ - \d+)
                        #{WORD}
                   )*
              }x


## - [ ] add a _build_time() helper here - why? why not?




##
##  GEO  (GEO_NAME)

  GEO_NAME_RE = %r{ #{WORD}
                     (?: [ ] #{WORD}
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


end # class Lexer
end # module Nano
