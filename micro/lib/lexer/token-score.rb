
module Micro
class Lexer

####
## generic score and shared score helpers

##  LOOKAHEAD
##    must be followed by space for now
##      maybe add  @ or [] later ( 1-1@Madrid or 1-1[aband.]) - why? why not?
SCORE_LOOKAHEAD = '(?= [ ]|$)'


 # e.g. p., p, pen, pen., etc.
 #          on pens, on pen., etc.
 #   note - add (unicode) word boundary (not followed by alphanum!)
 #             e.g. will not match penny etc.
 P_EN  =  %r{
                 (?:  (?: (?: on [ ])?
                          (?: pens | pen\.? )
                       )
                     | p\.?
                 )
                 (?! \p{Word})
             }x

  ##   check - allow Aet too - why? why not?
  ##              or A.e.t ??
  # note: make last . optional (e.g a.e.t) allowed too
  AET_EN =   %r{
                 (?: aet | a\.e\.t\.? )
                    (?! \p{Word})
              }x


   SCORE_P  = %r{ (?<p1>\d{1,2})  - (?<p2>\d{1,2}) }x
   SCORE_ET = %r{ (?<et1>\d{1,2}) - (?<et2>\d{1,2}) }x
   SCORE_FT = %r{ (?<ft1>\d{1,2}) - (?<ft2>\d{1,2}) }x
   SCORE_HT = %r{ (?<ht1>\d{1,2}) - (?<ht2>\d{1,2}) }x

   SCORE_P__EN  = %r{ #{SCORE_P}  [ ]* #{P_EN}  }x
   SCORE_ET__EN = %r{ #{SCORE_ET} [ ]* #{AET_EN} }x


   ## use SCCORE_AGG_EN_UP(FRONT) or such - why? why not?
   SCORE_AGG = %r{ agg\.? [ ] (?<agg1>\d{1,2}) - (?<agg2>\d{1,2}) }x





#   note - add (unicode) word boundary (not followed by alphanum!)
#             e.g. will not match 12-12b or even 12-133 etc.
#
#   check - maybe add dash (-) to (to avoid 12-12-24 match or such)
#     or better require space lookahead (and end-of-line and [ or such) - why? why not?
#                    1-2[awarded]  -- possible? require space - why? why not?

SCORE_RE = %r{(?<score>
                    (?<score1>\d{1,2}) - (?<score2>\d{1,2})
                    #{SCORE_LOOKAHEAD}
                )}x


def _build_score( m )
                 m = m.named_captures.transform_keys(&:to_sym)

            ##  note - score is "generic"
            ##      might be full-time (ft) or
            ##         after extra-time (aet) or such
            ##         or even undecided/unknown
            ##    thus, use score1/score2 and NOT ft1/ft2
            ##      thus, use (simply an) array e.g. [1,2]
            ##           and NOT hash (table) e.g. { ft: [1,2] } !!!
            ##           maybe in future use (more verbose) { result: [1,2] }

            score  = [m[:score1].to_i(10),
                      m[:score2].to_i(10)]

           score
end


end  # class Lexer
end  # module Micro
