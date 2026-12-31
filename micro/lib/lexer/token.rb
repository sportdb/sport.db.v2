
module Micro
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

# or

## ▪ Round 1   -- BLACK SMALL SQUARE e.g. ▪
## -- Round 1
##
## :: Round 1
## ─ Round 1   -- fix- fix - add unicode name here !!!
##
##  note:   :: Round 1  and
##          ─ Round 1      RETIRED - NOT IN USE FOR NOW

=begin
                     (?<text>
                               ## must start with char (non-space) - why? why not?
                               ###   1st round
                               ##  allow numbers e.g. Group A - 1
                               ##
                               ##  note - CANNOT incl. :| !!!
                               ##   used for markers for defs/definitions
                               [^:|]+?   ## use non-greedy
                            )
=end


ROUND_HEADER_RE = %r{   \A
                           [ ]*   ## ignore leading spaces (if any)
                          (    (?<marker>  ▪)
                            | -(?<marker>  -)
                          )
                           [ ]*
                            #{ROUND_NAMES_RE}
                            [ ]*  ## ignore trailing spaces (if any)
                            (
                               \k<marker>+ [ ]*
                            )?
                          \z
                       }x


##
## note - date header allows optional leading dash (-)
##   e.g.  -  Feb 4
##    note -  optional leading spaces allowed; and space between dash and date required

 DATE_HEADER_RE = %r{ \A
                         [ ]*
                            ## note - date header allows optional leading dash (-)
                           (  - [ ]+  )?
                           #{DATE_RE}
                         [ ]*  ## ignore trailing spaces (if any)
                      \z
                      }x

 ## note - eats-up trailing whitespaces!!
 DATE_HEADER_MARKER_RE = %r{
                             - [ ]+
                             (?= #{DATE_RE})
                          }x




## opening round marker (unicode or ascii-style)
##   note - using conditional syntax e.g. (?(<name>)yes|no)

ROUND_DATE_HEADER_RE = %r{
    \A
      [ ]*

       (  (?<dash> -(?<marker> -))
                 | (?<marker> ▪)
       )

      [ ]*

      ## round name(s)
      #{ROUND_NAMES_RE}

      ## note - ascii-style requires two spaces!!! keep why? why not?
      ##  e.g. allow or break on
      ##       -- Pole Sud-Est - Jun 26
      ##       -- Pole Sud-Est- Jun 26

      (?(<dash>)    [ ]{2,}
                  | [ ]* )

      ## required trailing round marker
      \k<marker>

      ## date must follow the closing marker
      [ ]+

      ## date
      #{DATE_RE}

      [ ]*
    \z
}x



## note - only followed by date (plus more) allowed for now
ROUND_PREFIX_RE = %r{

       (  (?<dash> -(?<marker> -))
                 | (?<marker> ▪)
       )

      [ ]*

      ## round name(s)
      #{ROUND_NAMES_RE}

      ## note - ascii-style requires two spaces!!! keep why? why not?
      ##  e.g. allow or break on
      ##       -- Pole Sud-Est - Jun 26
      ##       -- Pole Sud-Est- Jun 26

      (?(<dash>)    [ ]{2,}
                  | [ ]* )

      ## required trailing round marker
      \k<marker>

      ## date must follow the closing marker
      ## date lookahead
      (?=  [ ]+
           #{DATE_RE}
           [ ]+
           [^ \n]      ## plus one non-space minimum
      )
}x





START_COMMENT_RE = %r{  \A
                         [ ]* ## optional leading space(s)
                          \#
                    }x

##    check/discuss: make - inline comment require trailing space
##                      e.g.   #1 vs # 1   - why? why not?
INLINE_COMMENT_RE = %r{  [ ]*      ## (eat-up) optional leading space(s) too - why? why not?
                              \# .*?
                          \z
                       }x



 SPACES_RE =    %r{ [ ]+ }x


 ## note - allow  _v_ or _-_    (leading & trailing space required)
 ##          - use (positive) lookbehind & lookahead for assertions
 ##   note - lookbehind only works with/requires fixed_anchor: true option in StringScanner
 VS_RE  = %r{
                  (?<= [ ])
                    (?:
                          vs\.? | v | -
                    )
                 (?= [ ])
              }x



 ##
 ## (match) status e.g.
 ##    [postponed]
 ##    [awarded]
 ##    etc.

  STATUS_RE = %r{
                 \[
                     (?<text> [^\]]*)
                 \]
               }x



end # class Lexer
end # module Micro
