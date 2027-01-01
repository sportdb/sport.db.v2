
module Micro
class Lexer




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



##  2-2 aet
##  2-2 aet (1-1, 0-0)
##  2-2 aet (1-1)
##
##  2-2 aet,  5-4 pen
##  2-2 aet (1-1, 0-0), 5-4 pen
##  2-2 aet (1-1),   5-4 pen

SCORE_FULL_ET = %r{
  (?<score_full>
                           #{SCORE_ET__EN}
                             (
                                 [ ]*
                                 \( [ ]* #{SCORE_FT}
                                    ( [ ]*,[ ]* #{SCORE_HT} )?
                                    [ ]*
                                 \)
                             )?
                             ( [ ]*,[ ]* #{SCORE_P__EN} )?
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
                 (
                   [ ]* \( [ ]* #{SCORE_HT} [ ]* \)
                    ( [ ]*,[ ]* #{SCORE_P__EN} )?
                         |
                   [ ]*,[ ]* #{SCORE_P__EN}
                 )
                 #{SCORE_LOOKAHEAD}
)}x


##  note: allow SPECIAL with penalty only
##      3-4 pen.  or 3-4p etc.
SCORE_FULL_P = %r{
  (?<score_full>
              #{SCORE_P__EN}
              #{SCORE_LOOKAHEAD}
)}x



## (quick) aggregate variant
##  e.g.  1-1 (agg. 4-2)
##        5-0 aet (agg. 5-3)
SCORE_FULL_AGG = %r{
  (?<score_full>
              (   #{SCORE_ET__EN}
                | #{SCORE_FT}
              )
             [ ]* \( [ ]* #{SCORE_AGG} [ ]* \)
              #{SCORE_LOOKAHEAD}
)}x



SCORE_FULL_RE =  Regexp.union(
  SCORE_FULL_AGG,   ## note - agg must go first!
  SCORE_FULL_ET,
  SCORE_FULL_FT,
  SCORE_FULL_P,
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

              score[:agg] = [m[:agg1].to_i(10),
                             m[:agg2].to_i(10)]  if m[:agg1] && m[:agg2]

              score
end



end  # class Lexer
end  # module Micro
