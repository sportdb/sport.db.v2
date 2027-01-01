module Micro
class Lexer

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
## e.g.  (aet)
SCORE_FULLER_MORE__ET__RE = %r{
      (?<score_fuller_more>
           \(
              (?<aet> #{AET_EN})
           \)
        )}x

##
## e.g.  (aet, 6-7 pen)
##       (aet, 4-5)  -- allow without  pen - why? why not?
SCORE_FULLER_MORE__ET_P__RE = %r{
      (?<score_fuller_more>
           \(
               (?<aet> #{AET_EN})
               [ ]* , [ ]*
                #{SCORE_P} ([ ]* #{P_EN})?
           \)
        )}x

##
## e.g. (pen 4-2)
SCORE_FULLER_MORE__FT_P__RE = %r{
        (?<score_fuller_more>
           \(
            #####
            ## opt) up-front (pre)
               (pen|p) [ ] #{SCORE_P}
          \)
        )}x




SCORE_FULLER_MORE_RE = Regexp.union(
  SCORE_FULLER_MORE__ET_P__RE,        ## e.g. (aet, 5-3 on pens) or (aet, 5-3)
  SCORE_FULLER_MORE__ET__RE,          ## e.g. (aet) or (a.e.t.)
  SCORE_FULLER_MORE__FT_P__RE,        ## e.g. (pen 5-3)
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
