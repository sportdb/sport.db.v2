
module Micro
class Lexer

##
## round header regexes
##  incl. hacky "folded" shortcuts
##   e.g.   round header + date header
##          round header + match (header)

####
#
##  note - use \A (instead of ^) - \A strictly matches the start of the string.
##
##  todo - add support for trailing markers e.g.
##    ▪ Round 1 ▪▪▪▪▪▪▪▪
##
##  check - allow without space (like in heading =Heading 1=) - why? why not?
##    ▪Round 1▪▪▪▪▪▪▪▪
##   or
##
## ▪ Round 1    -- BLACK SMALL SQUARE e.g. ▪
## -- Round 1
##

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


end # class Lexer
end # module Micro
