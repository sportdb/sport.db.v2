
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



=begin
SCORE_FULLER_MORE_RE = Regexp.union(
  SCORE_FULLER_MORE__FT__RE,          ## e.g. (ft)
  SCORE_FULLER_MORE__HT__RE,          ## e.g. (ht)
  SCORE_FULLER_MORE__HT_FT__RE,       ## e.g. (HT 2-1)
  SCORE_FULLER_MORE__ET_P__RE,        ## e.g. (aet, win 5-3 on pens)
  SCORE_FULLER_MORE__ET__RE,          ## e.g. (aet)
  SCORE_FULLER_MORE__FT_ET__RE,       ## e.g. (aet 3-2) - (SPECIAL) incl. after extra-time score!!
  SCORE_FULLER_MORE__FT_P__RE,        ## e.g. (win 5-3 on pens)
  SCORE_FULLER_MORE__FT_AGG__RE,      ## e.g. (win 5-4 on aggregate)
  SCORE_FULLER_MORE__FT_AGG_AWAY__RE, ## e.g. (3-3 on aggreate, win 2-1 on away goals)
  SCORE_FULLER_MORE__ET_AGG_P__RE,    ## e.g. (aet, 3-3 on aggregate, win 5-2 on pens)

  SCORE_FULLER_MORE__HT_FT__CLASSIC_RE,   ## e.g. (2-1)  half-time !!!!
)
=end


##
## e.g. (pen 4-2)

SCORE_FULLER_MORE__FT_P__RE = %r{
        (?<score_fuller_more>
           \(
            #####
            ## opt) up-front (pre)
                      (
                         (pen|p) [ ]
                         (?<p1>\d{1,2}) - (?<p2>\d{1,2})
                       )
          \)
        )}x


##
## e.g.  (aet)
SCORE_FULLER_MORE__ET__RE = %r{
      (?<score_fuller_more>
           \(
               (?<aet>  aet | a\.e\.t\.?)
           \)
        )}x

##
## e.g.  (aet, 6-7 pen)
##       (aet, 4-5)  -- allow without  pen - why? why not?
SCORE_FULLER_MORE__ET_P__RE = %r{
      (?<score_fuller_more>
           \(
               (?<aet>  aet | a\.e\.t\.?)
               , [ ]*
                (?<p1>\d{1,2}) - (?<p2>\d{1,2})
                 (  [ ]* (pen|p))?
           \)
        )}x




SCORE_FULLER_MORE_RE = Regexp.union(
  SCORE_FULLER_MORE__ET_P__RE,        ## e.g. (aet, win 5-3 on pens)
  SCORE_FULLER_MORE__ET__RE,          ## e.g. (aet)
  SCORE_FULLER_MORE__FT_P__RE,        ## e.g. (win 5-3 on pens)
 )


def _build_score_fuller_more( m )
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

              ## add flag in score for et/ft/ht
              ##    used for "dangling" (generic) score
              score[:score] = 'et'   if m[:aet]
              score
end



end  # class Lexer
end  # module Micro
