##  FIX/TODO
## - [x]  use charpos for StringScanner!!
#  - [ ]  use ERROR token or always issue END token for match line!!

#  - [ ]  make DATE and TIME regex required lookahead => space or end-of-line  (?= [ ]|$) !!!



require 'strscan'
require 'date'



module Nano

  ## error/warn (diagnostic) message
  Diag = Struct.new(:msg,
                    :line,
                    :col,
                    keyword_init: true ) do
    def to_s
      "line #{line}, col #{col}: #{msg}"
    end
  end



  ## ft = full-time, ht = half-time, et = after extra time, p = penalty shoot-out
  ## each is nil or [home, away]
  Score = Struct.new(:result,
                     :ft, :ht, :et, :p,
                     keyword_init: true) do
    def aet?()  !et.nil?;  end
    def pen?()  !p.nil?;   end

    def to_s
      s = []
      s << "#{result.join('-')}"  if result
      ###
      s << "#{et.join('-')} aet"  if et
      s << "#{ft.join('-')} ft"   if ft
      s << "#{ht.join('-')} ht"   if ht
      s << "#{p.join('-')} pen"   if p
      s.join(', ')
    end
  end


  Match = Struct.new(:headings,   ## e.g. ["Champions League", "Group A"] - outermost first
                     :round,      ## e.g. "Quarter-finals - 1st Leg" or nil
                     :date,       ## Date or nil
                     :time,       ## "HH:MM" or nil
                     :team1,
                     :team2,
                     :score,      ## Score or nil
                     :geo,        ## e.g. ["Camp Nou", "Barcelona"] or nil
                     :status,     ## e.g. "postponed" or nil
                     keyword_init: true) do
    def to_s
      [date&.iso8601, time, "#{team1} v #{team2}", score&.to_s,
       (geo ? "@ #{geo.join(', ')}" : nil),
       (status ? "[#{status}]" : nil),
       (round ? "▪ #{round}" :nil)].compact.join('  ')
    end
  end

end  # module Nano




require_relative 'nano/token-date--names'
require_relative 'nano/token-date'
require_relative 'nano/token-score'
require_relative 'nano/token-names'
require_relative 'nano/token'

require_relative 'nano/lexer'



require_relative 'nano/parser'
