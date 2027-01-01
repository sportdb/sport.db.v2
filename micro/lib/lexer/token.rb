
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



##
## note - date header allows optional leading dash (-)
##   e.g.  -  Feb 4
##    note -  optional leading spaces allowed; and space between dash and date required


  YEAR_HEADER_RE = %r{ \A
                         [ ]*
                          (  - [ ]+  )?
                          (?<year> \d{4})
                         [ ]*  ## ignore trailing spaces (if any)
                       \z
                      }x

 DATE_HEADER_RE = %r{ \A
                         [ ]*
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
                     (?<text>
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







## add support for WO or W-0 too - why? why not?
INLINE_WO_RE = %r{
                   (?<inline_wo>
                         (?<= [ ])
                            (?<text> w/o)
                         (?= [ ]) ## POSITIVE lookahead - requires space
               )}x   ## note - NOT case insensitive


####
#  awd/awd.                [awarded]
#   AWD
#   note - recommendation is to allways include score
#            thus, use/prefer SCORE_AWD e.g. 0-3 awd
INLINE_AWD_RE =  %r{
                   (?<inline_awd>
                         (?<= [ ])
                           (?<text> awd\.?)
                         (?= [ ])  ## POSITIVE lookahead - requires space
               )}x   ## note - NOT case insensitive


INLINE_STATUS_RE = Regexp.union(
  INLINE_AWD_RE,
  INLINE_WO_RE,
)



end # class Lexer
end # module Micro
