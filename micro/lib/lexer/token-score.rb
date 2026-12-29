
module Micro
class Lexer


##  LOOKAHEAD
##    must be followed by space for now
##      maybe add  @ or [] later ( 1-1@Madrid or 1-1[aband.]) - why? why not?
SCORE_LOOKAHEAD = '(?= [ ]|$)'


###
#  score notation/format   (football.txt, micro edition)
#    basic/generic (result)    =>     1-1                           // ?? unknown/undecided
#
#    ft + ht                   =>     1-1 (0-0)                     // FT (HT)
#
#    after extra-time variants =>     2-2 aet                       // ET
#                                     2-2 aet (1-1, 0-0)            // ET (FT,HT)
#                                     2-2 aet (1-1)                 // ET (FT)
#     b) with penalty shootout        2-2 aet,  5-4 pen             // ET, PEN
#                                     2-2 aet (1-1, 0-0), 5-4 pen   // ET (FT,HT), PEN
#                                     2-2 aet (1-1), 5-4 pen        // ET (FT), PEN
#
#    pen (only)                =>     4-3 pen.                      // PEN
#     -- no extra time!!
#    ft + pen                  =>     1-1, 4-3 pen.                 // FT, PEN
#    f+ + ht + pen                    1-1 (0-0), 4-3 pen.           // FT (HT), PEN


 # e.g. p., p, pen, pen., etc.
 #   note - add (unicode) word boundary (not followed by alphanum!)
 #             e.g. will not match penny etc.
 P_EN  =  %r{
                (?: pens | pen\.? | p\.? )
                 (?!\p{Word})
             }ix

  ## fix - change ET_EN  to AET_EN!!! - why? why not?
  ##   check - allow Aet too - why? why not?
  ##              or A.e.t ??
  # note: make last . optional (e.g a.e.t) allowed too
  ET_EN =   %r{
                 (?: aet | a\.e\.t\.? )
                    (?!\p{Word})
              }ix


   SCORE_P  = %r{ (?<p1>\d{1,2})  - (?<p2>\d{1,2})  [ ]* #{P_EN}  }x
   SCORE_ET = %r{ (?<et1>\d{1,2}) - (?<et2>\d{1,2}) [ ]* #{ET_EN} }x
   SCORE_FT = %r{ (?<ft1>\d{1,2}) - (?<ft2>\d{1,2}) }x
   SCORE_HT = %r{ (?<ht1>\d{1,2}) - (?<ht2>\d{1,2}) }x




##  2-2 aet
##  2-2 aet (1-1, 0-0)
##  2-2 aet (1-1)
##
##  2-2 aet,  5-4 pen
##  2-2 aet (1-1, 0-0), 5-4 pen
##  2-2 aet (1-1),   5-4 pen

SCORE_FULL_ET = %r{
  (?<score_full>
                           #{SCORE_ET}
                             (?:
                                 [ ]*
                                 \( [ ]* #{SCORE_FT}
                                    (?: [ ]*,[ ]* #{SCORE_HT} )?
                                    [ ]*
                                 \)
                             )?
                             (?: [ ]*,[ ]* #{SCORE_P} )?
                             #{SCORE_LOOKAHEAD}
)}x


## e.g. 2-1 (1-1)
##  or  2-2 (1-1), 4-3 pen
##  -or-
### special case (i)  - full time with penalties
##          2-2, 3-4 pen.
SCORE_FULL_FT = %r{
  (?<score_full>
                #{SCORE_FT}
                 (?:
                   [ ]* \( [ ]* #{SCORE_HT} [ ]* \)
                    (?: [ ]*,[ ]* #{SCORE_P} )?
                         |
                   [ ]*,[ ]* #{SCORE_P}
                 )
                 #{SCORE_LOOKAHEAD}
)}x


##  note: allow SPECIAL with penalty only
##      3-4 pen.  or 3-4p etc.
SCORE_FULL_P = %r{
  (?<score_full>
              #{SCORE_P}
              #{SCORE_LOOKAHEAD}
)}x



SCORE_FULL_RE =  Regexp.union(
  SCORE_FULL_ET,
  SCORE_FULL_FT,
  SCORE_FULL_P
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
