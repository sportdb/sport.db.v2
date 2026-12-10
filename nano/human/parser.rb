require 'date'



module Nano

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




class Parser



  attr_reader :matches, :errors


=begin
  ## convenience: lex + parse in one go
  ## returns [matches, errors] - errors incl. lexer errors, sorted by line
  def self.parse_text( txt )
    parser  = new( tokens, lexer_errors: lexer.errors )
    matches = parser.parse
    [matches, (lexer.errors + parser.errors).sort_by { |e| [e.line, e.col] }]
  end
=end


  def initialize( txt )
    lexer   = Lexer.new( txt )
    @tokens  = lexer.tokenize
    @errors  = []+lexer.errors
  end





  def consume()   @tokens.shift; end
  def take(*types)
        @tokens.shift   if @tokens.first && types.include?( @tokens.first.type )
  end




  HEADING_TYPES = %i[H1 H2 H3 H4 H5 H6].freeze

  def parse
    @matches  = []

    @headings = []
    @round    = nil
    @date     = nil


     while @tokens.first


      case @tokens.first.type
      when :BLANK
          consume()  # nothing to do
      when :ERROR
         # the lexer replaced the broken line with one :ERROR token and already reported it
         consume()
      when *HEADING_TYPES
          on_heading()
       when :ROUND_HEADER
          @round = consume().value
          @date  = nil
       when :DATE_HEADER
          @date = _build_date( consume() )
       else
         parse_match
       end
      end


    @matches
  end




  def on_heading
    tok = consume()
    level = tok.type.to_s[1..-1].to_i      # :H2 => 2
    @headings = @headings.first( level-1 )   # drop this and all deeper levels
    @headings[level-1] = tok.value           # (pads with nil if a level was skipped)
    @round = nil
    @date  = nil
  end


  def parse_match

    date_tok   = take( :DATE )
    time_tok   = take( :TIME )

    team1_tok  = take( :TEAM )
    vs_tok     = take( :VS )
    team2_tok  = take( :TEAM )

    unless team1_tok && vs_tok && team2_tok
      error( "malformed match line - expected TEAM VS TEAM", @tokens.first )
      ## take_until( :END, :ROUND_HEADER, :BLANK, :DATE_HEADER, *HEADING_TYPES)
      return
    end


    score_tok  = take( :SCORE, :SCORE_FULL )
    geo_tok    = take( :GEO )
    status_tok = take( :STATUS )

    unless @tokens.first.type == :END
      error( "unexpected #{@tokens.first.type} in match line", @tokens.first )
      return
    end
    consume()  ## :END


    date = @date
    if date_tok
      date = _build_date( date_tok )
      return  unless date            # error already reported
      @date = date                   # carries forward
    end

    @matches << Match.new( headings: @headings.compact,
                           round:    @round,
                           date:     date,
                           time:     time_tok ? format( '%02d:%02d', time_tok.value[:h], time_tok.value[:m] ) : nil,
                           team1:    team1_tok.value,
                           team2:    team2_tok.value,
                           score:    score_tok ? _build_score( score_tok ) : nil,
                           geo:      geo_tok&.value,
                           status:   status_tok&.value )
  end


  def _build_score( tok )
    v = tok.value
    v = { result: v }  if v.is_a?( Array )

    Score.new(  result: v[:result],
                ft: v[:ft], ht: v[:ht], et: v[:et], p: v[:p] )
  end



  def _build_date_v0( tok )
    h = tok.value      # { y:, m:, d: }

    if Date.valid_date?( h[:y], h[:m], h[:d] )
      Date.new( h[:y], h[:m], h[:d] )
    else
      error( "invalid date #{format('%04d-%02d-%02d', h[:y], h[:m], h[:d])}", tok )
      nil
    end
  end


### check - rename last_year to running_last_year to make intent clearer - why? why not?
##
##  todo - add start_year flag  (only if flag true - update/enable start_year machinery!!)
  def _build_date( tok )

    h = tok.value      # { y:, m:, d: }

    m  = h[:m]
    d  = h[:d]
    y  = h[:y]
    ## yy = h[:yy]
    wday = h[:wday]


    if m.nil? || d.nil?
      puts "[debug] !! ERROR - _build_date required month or day missing:"
      pp [m,d,y,yy,wday,start]
      exit 1
    end


    if y.nil?   ## try to calculate year
      if @last_year   ## use new formula
         y = @last_year
      else
         puts "!! ERROR - _build_date - year expected for (first) date; cannot infer/guess; sorry"
         exit 1
      end
    else
      ### note - reset @start to new date
      ##            use @last_year
        @last_year = y
        puts "  [debug] _build_date - set running last_year to #{y}"
    end


      ### todo/fix
      ###  check/validate  wday here too if present - why? why not?

      if Date.valid_date?( y, m, d )
         Date.new( y, m, d )
      else
        error( "invalid date #{format('%04d-%02d-%02d', y, m, d)}", tok )
        nil
      end
  end






  def error( msg, tok )
    diag = Diag.new( msg: msg, line: tok.line, col: tok.col )
    pp diag
    @errors << diag
    nil
  end

end  ## class Parser
end  ## module Nano
