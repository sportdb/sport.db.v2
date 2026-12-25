

module Nano
  ## ft = full-time, ht = half-time, et = after extra time, p = penalty shoot-out
  ## each is nil or [home, away]
  Score = Struct.new(:result,
                     :ft, :ht, :et, :p,
                     keyword_init: true) do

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


     def as_json
        data = {}
        if result
            ## keep array - why? why not?
            ##   check for et/ft/ht/p present - why? why not?
            data = result
        else
           data['et'] = et    if et
           data['ft'] = ft    if ft
           data['ht'] = ht    if ht
           data['p']  = p     if p
        end
        data
     end
  end


  Match = Struct.new(:sects,      ## e.g. ["Champions League", "Group A"] - outermost first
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
       (round ? "▪ #{round}" : nil)].compact.join('  ')
    end

    def as_json
        data = {}

       ## note - for struct do NOT use @date, @team1, @team2, etc.
       ##           internal state is different!!!

       ## check round
       if round
           data['round'] = round.join( ', ')
       end


  if date
    ## assume 2020-09-19 date format!!
    data['date']  = date.is_a?( String ) ? date : date.strftime('%Y-%m-%d')
  end

  data['time']  = time           if time



    data['team1'] =  team1
    data['team2'] =  team2

  ## note - score might be
  ##           1) array e.g. [0,1]   -- e.g. uses reported key internally
  ##           2) hash  e.g. { 'ft' [0,1] } etc.
  ##  note - w/o (walkout)  do NOT add empty score

   ## note:
   ##   use/assume full-time (ft) if reported - why? why not?
   ##     in future check for score note or such
   ##      to  use "plain" array or such - why? why not?

    data['score'] = score.as_json      if score


    data['status'] = status         if status

    ## fix-fix-fix
    ##   add group upstream!!
    ## data['group']  = @group   if @group

  if geo
       ## note: might be array of string e.g. ['Wembley', 'London']
       ##
       ##  todo/check - auto-join to string - why? why not?
       ##                   e.g.  ['Wembley', 'London']
       ##                     to   'Wembley, London'
       ##   note - auto-join geo tree for now
       data['ground'] = geo.join(', ')
  end

        data
    end # method as_json
  end  # class Match

end  # module Nano
