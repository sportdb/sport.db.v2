module Nano
class Lexer

##
##  TEAM (TEAM_NAME)
##    e.g.   Arsenal
##           FC Barcelona
##           1. FC Köln
##           etc.


   ## note - check "upstream" that home/away team incl. min one alpha char!
  TEAM_WORD = %r{  [\p{L}0-9.'&/-]+ }x

  ## note - words break on _v_ or _-_ (VS)
  HOME_RE = %r{ #{TEAM_WORD}
                   (?: [ ]  (?! (?: vs\.?|v|-) [ ]+)
                        #{TEAM_WORD}
                   )*
              }x

  ## note - words break on _1-1 (SCORE)
  AWAY_RE =  %r{ #{TEAM_WORD}
                  (?: [ ]  (?! \d+ - \d+)
                        #{TEAM_WORD}
                   )*
              }x



##
##  GEO  (GEO_NAME)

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


end # class Lexer
end # module Nano
