
module Nano
class Lexer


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


end # class Lexer
end # module Nano
