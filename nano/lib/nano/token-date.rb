
module Nano
class Lexer


# e.g.  Fri Aug 9
#       Fri  Aug 9
##      Fri, Aug 9
##      Fri, Aug 9 2024
##      Fri, Aug 9, 2024
##           Aug 9, 2024
##           Aug 9, 2024
##   note - eat-up optional comma after DAY_NAMES!!
##
##      note - Fri Aug/9  no longer supported!!!
DATE_I_RE = %r{
(?<date>
  \b
     ## optional day name
     ((?<day_name>#{DAY_NAMES})
           (?: ,?[ ]+)
     )?
     (?<month_name>#{MONTH_NAMES})
          [ ]
     (?<day>\d{1,2})
          \b
     ## optional year
     (      ,? [ ]       ## note - comma optinal with single space required for now
            (?<year>\d{4})        ## optional year 2025 (yyyy)
              \b
     )?
)}ix



###
# e.g. 3 June  or 10 June
##   note - allow more spaces between  DAY_NAMES and DAY e.g.
##    Sun  1 Mar
##    Wed  4 Mar
##    Sat 14 Mar
##    Sat 11 Apr
##    Sat 11 Apr 2021
##
##    Sat, 11 Apr
##   note - eat-up optional comma after DAY_NAMES!!
##

DATE_II_RE = %r{
(?<date>
  \b
     ## optional day name
     ((?<day_name>#{DAY_NAMES})
           (?: ,?[ ]+)
     )?
     (?<day>\d{1,2})
         [ ]
     (?<month_name>#{MONTH_NAMES})
          \b
     ## optional year
     (  [ ]
        (?:
           (?<year>\d{4})        ## optional year 2025 (yyyy)
        )
        \b
     )?
)}ix


# e.g. iso-date  -  2011-08-25
##   note - allow/support ("shortcuts") e.g 2011-8-25  or 2011-8-3 / 2011-08-03 etc.
DATE_III_RE = %r{
(?<date>
  \b
   (?<year>\d{4})
       -
   (?<month>\d{1,2})
       -
   (?<day>\d{1,2})
  \b
)}ix

##  starting w/  day/month/year e.g.  25-08-2011
DATE_III_B_RE = %r{
(?<date>
  \b
     ## optional day name
     ((?<day_name>#{DAY_NAMES})
          (?: ,?[ ]+)
     )?
   (?<day>\d{1,2})
       -
   (?<month>\d{1,2})
       -
   (?<year>\d{4})
  \b
)}ix





#############################################
# map tables
#  note: order matters; first come-first matched/served
DATE_RE = Regexp.union(
   DATE_I_RE,
   DATE_II_RE,
   DATE_III_RE    ## e.g. 1973-08-14

)







def _build_date( m )
             m = m.named_captures.transform_keys(&:to_sym)

            date = {}
         ## map month names
         ## note - allow any/upcase JULY/JUL etc. thus ALWAYS downcase for lookup
            date[:y]  = m[:year].to_i(10)  if m[:year]
            ## check - use y too for two-digit year or keep separate - why? why not?
            ## date[:yy] = m[:yy].to_i(10)    if m[:yy]    ## two digit year (e.g. 25 or 78 etc.)
            date[:m] = m[:month].to_i(10)  if m[:month]
            date[:m] = MONTH_MAP[ m[:month_name].downcase ]   if m[:month_name]
            date[:d]  = m[:day].to_i(10)   if m[:day]
            date[:wday] = DAY_MAP[ m[:day_name].downcase ]   if m[:day_name]

            date
end





 TIME_RE   =  %r{(?<time>
                    (?<hour>\d{1,2})
                      :
                    (?<minute>\d{2})
                )}x

def _build_time( m )
             m = m.named_captures.transform_keys(&:to_sym)

             time = {}

              hour     = m[:hour].to_i(10)  ## allow 08/07/etc.
              minute   = m[:minute].to_i(10)

              ##   check if 24:00 possible? or only 0:00 (23:59)
              unless (hour   >=0 && hour   <=23) &&
                     (minute >=0 && minute <=59)
                 raise ArgumentError, "parse error - time >#{m[:time]}< out-of-range"
              end

              time[:h] = hour
              time[:m] = minute

              time
end




## todo/check - move date header into token..rb - why? why not?


 DATE_HEADER_RE = %r{ \A
                         [ ]*
                           #{DATE_RE}
                         [ ]*  ## ignore trailing spaces (if any)
                      \z
                      }x


end  # class Lexer
end  # module Nano
