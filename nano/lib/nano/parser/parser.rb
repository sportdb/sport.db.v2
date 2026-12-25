


module Nano


class Parser



  attr_reader :title,
              :matches,
              :errors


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




  def parse
    @matches  = []

    @title    = nil    ## heading 1/h1  - note - only one title/h1 allowed
                       ##    others skipped/ignored and reported as errors!!!

    ## state
    @sects = []         ## "stack/trail" of sections h2 to h6 (excludes h1)

    @round    = nil
    @date     = nil
    @time     = nil


     while @tokens.first


      case @tokens.first.type
      when :ERROR
         # the lexer replaced the broken line with one :ERROR token and already reported it
         consume()
         ## note - reset state date/time on error; to avoid weird inheritance date errors
         @date = nil
         @time = nil
      when :H1                     then on_title()
      when :H2, :H3, :H4, :H5, :H6 then on_sect()
      when :BLANK                  then on_blank()
      when :ROUND_HEADER           then on_round_header()
      when :DATE_HEADER            then on_date_header()
      else
         parse_match
      end
     end


    @matches
  end


##
##  round,date,time inheritance rules
##     - ON heading
##            reset @state to nil  (keep round - why? why not?)
##     - ON round_header
##            set @state.round, @state.date&time to nil
##    -  ON date_header
##            set @state.date, reset @state.time to nil, keep round!
##    -  ON blank
##            rest @state.date&time to nil, keep round!
##    -  ON match
##         a) with date&time   => set @state.date & time
##         b) with date        => set @state.date; reset @state.time to nil
##         c) with time        => use @state.date and set @state.time
##         d) with no time&time => use @state.date & time


  def on_title   ## on heading 1/h1
    tok = consume()

    if @title   ##  title already present; report duplicate title/h1 error!!!
      error( "duplicate h1/title", tok )
    else
       @title = tok.value

##
## convenience hack
##   try to extract year in the format of 2026 or 2026/7 or 2026/2027
##                                                2026-27 or 2026-2027
      if m=@title.match( %r{
                           \b (?<start_year> \d{4})
                              (?:
                                  [/-] (?: \d{1,2}|\d{4})
                              )?
                            \b
                           }x
                     )
          @last_year = m[:start_year].to_i(10)

          puts "  [debug] _build_date - set running last_year to #{@last_year}; extracted from title"
      end
    end

    @round = nil
    @date  = nil
    @time  = nil
  end

  def on_sect
    tok = consume()
    level = tok.type.to_s[1..-1].to_i      # :H2 => 2

    # drop this and all deeper levels
    #   note - starting with h2, thus, index for h2=>0, h3=>1
    #   e.g.  @sects.first(0) =>  []
    #         @sects.first(1) =>  [h2]      -- 1 is count, thus, first one
    #         @sects.first(2) =>  [h2,h3]   --                   first two etc.
    @sects = @sects.first( level-2 )
    @sects[level-2] = tok.value           # note - pads with nil if a level was skipped

    @round = nil
    @date  = nil
    @time  = nil
  end

  def on_blank
     consume()
     @date = nil
     @time = nil   ## note - yes, keep round
  end

  def on_round_header
     @round = consume().value
     @date  = nil
     @time  = nil
  end

  def on_date_header
     @date = _build_date( consume() )
     @time = nil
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
      @date = date                   # carries forward (inheritance)
      @time = nil                    ## reset time (inheritance)
    end

    time = @time
    if time_tok
      time = _build_time( time_tok )
      @time = time                   # carries forward (inheritance)
    end

    @matches << Match.new( sects:    @sects,
                           round:    @round,
                           date:     date,
                           time:     time,
                           team1:    team1_tok.value,
                           team2:    team2_tok.value,
                           score:    score_tok ? _build_score( score_tok ) : nil,
                           geo:      geo_tok&.value,
                           status:   status_tok&.value )
  end





  def _build_score( tok )
    v = tok.value
    if v.is_a?( Array )
      Score.new(  result: v )
    else
      Score.new( ft: v[:ft], ht: v[:ht], et: v[:et], p: v[:p] )
    end
  end


  def _build_time( tok )
     h = tok.value    # { h:, m: }

     '%02d:%02d' %  [h[:h], h[:m]]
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
    ## wday = h[:wday]


    ## if m.nil? || d.nil?
    ##  puts "[debug] !! ERROR - _build_date required month or day missing:"
    ##  pp [m,d,y,yy,wday,start]
    ##  exit 1
    ## end


    if y.nil?   ## try to calculate year
      if @last_year   ## use new formula
         y = @last_year
      else
         error( "year expected for (first) date; _build_date cannot infer/guess", tok )
         return nil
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
