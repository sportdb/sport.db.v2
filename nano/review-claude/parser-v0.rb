=begin

usage:

matches, errors = NanoParser.parse_text(File.read("cl.txt"))   # lex + parse, errors merged and sorted
puts matches

# or, with tokens you already have:
parser  = NanoParser.new(lexer.tokenize, lexer_errors: lexer.errors)
matches = parser.parse


Context inheritance:

H1–H6 form a stack, so a new H2 drops any deeper headings.

A heading or a round header resets the current round and date.

A date, whether from a DATE_HEADER or inline on a match line,
carries forward to following matches.

A time is never inherited.

These are my assumptions about the format.
If the spec says otherwise (say, dates should survive a round change),
each rule is a single line to change.

---


Invalid dates (like 2024-02-31) produce a diagnostic.
An invalid inline date skips that match.
An invalid date header clears the current date,
so later matches don't silently get a stale one.

A plain SCORE [2,1] is treated as full-time.
Both token shapes end up in the same Score, which hides the SCORE/SCORE_FULL
 inconsistency from consumers.

It only calls .type/.value/.line/.col on tokens,
so the tests use hand-built tokens and don't need the lexer.

=end




# Parser for the Nano Football.TXT format
#
# Consumes the token stream of NanoLexer and returns an array of Match structs.
#
#   matches, errors = NanoParser.parse_text(txt)
#
# or, if you already have tokens:
#
#   parser  = NanoParser.new(tokens, lexer_errors: lexer.errors)
#   matches = parser.parse
#   parser.errors
#
# The parser only relies on tokens responding to #type, #value, #line (duck typing),
# so it does not need to require the lexer (only parse_text does).
#
# Context rules (what a match inherits from the lines above it):
#   - headings   H1..H6 form a stack; a new Hn drops all deeper headings
#   - round      the last ROUND_HEADER (reset by any heading or round header change)
#   - date       the last DATE_HEADER, or the last inline DATE on a match line
#                (an inline date carries forward to following matches)
#                reset by any heading or round header
#   - time       NEVER inherited - only what is on the match line itself
#
# Grammar (one line = one statement; the lexer emits :END after each match line):
#
#   match :=  DATE? TIME? TEAM VS TEAM (SCORE | SCORE_FULL)? GEO? STATUS? END

require 'date'
require 'set'


class NanoParser

  ## ft = full-time, ht = half-time, et = after extra time, p = penalty shoot-out
  ## each is nil or [home, away]
  Score = Struct.new(:ft, :ht, :et, :p, keyword_init: true) do
    def aet?()  !et.nil?;  end
    def pen?()  !p.nil?;   end

    ## score at the end of play (before penalties): after extra time if played, else full-time
    def result()  et || ft;  end

    def to_s
      s = []
      s << "#{et.join('-')} aet"  if et
      s << "#{ft.join('-')} ft"   if ft
      s << "#{ht.join('-')} ht"   if ht
      s << "#{p.join('-')} pen"   if p
      s.join(', ')
    end
  end


  Match = Struct.new(:line,       ## line no. of the match line in the source
                     :headings,   ## e.g. ["Champions League", "Group A"] - outermost first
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
       (status ? "[#{status}]" : nil)].compact.join('  ')
    end
  end


  Diag = Struct.new(:msg, :line, :col, keyword_init: true) do
    def to_s
      "line #{line}, col #{col}: #{msg}"
    end
  end


  HEADING_TYPES = %i[H1 H2 H3 H4 H5 H6].freeze


  attr_reader :matches, :errors


  ## convenience: lex + parse in one go
  ## returns [matches, errors] - errors incl. lexer errors, sorted by line
  def self.parse_text( txt )
    lexer   = NanoLexer.new( txt )
    tokens  = lexer.tokenize
    parser  = new( tokens, lexer_errors: lexer.errors )
    matches = parser.parse
    [matches, (lexer.errors + parser.errors).sort_by { |e| [e.line, e.col] }]
  end


  ## lexer_errors - used only to avoid reporting a broken line twice
  ##   (the lexer leaves lines with errors without a closing :END token)
  def initialize( tokens, lexer_errors: [] )
    @tokens = tokens
    @lexer_error_lines = lexer_errors.map { |e| e.line }.to_set
  end


  def parse
    @matches  = []
    @errors   = []
    @headings = []
    @round    = nil
    @date     = nil

    ## the lexer is line-oriented, so group tokens by line no.
    ##   (also keeps us in sync if a line is cut short by a lexer error)
    @tokens.chunk_while { |a, b| a.line == b.line }.each do |toks|
      parse_line( toks )
    end

    @matches
  end


  private

  def parse_line( toks )
    first = toks.first

    case first.type
    when :BLANK
      # nothing to do
    when *HEADING_TYPES
      on_heading( first )
    when :ROUND_HEADER
      @round = first.value
      @date  = nil
    when :DATE_HEADER
      @date = to_date( first )     # nil (plus error) if invalid
    else
      parse_match( toks )
    end
  end


  def on_heading( tok )
    level = tok.type.to_s[1..-1].to_i      # :H2 => 2
    @headings = @headings.first( level-1 )   # drop this and all deeper levels
    @headings[level-1] = tok.value           # (pads with nil if a level was skipped)
    @round = nil
    @date  = nil
  end


  def parse_match( toks )
    ## no :END => the lexer gave up on this line (and has already reported why)
    unless toks.last.type == :END
      error( "incomplete match line - skipped", toks.last )  unless @lexer_error_lines.include?( toks.first.line )
      return
    end

    q    = toks.dup
    take = ->(*types) { q.shift  if q.first && types.include?( q.first.type ) }

    date_tok   = take.( :DATE )
    time_tok   = take.( :TIME )
    team1_tok  = take.( :TEAM )
    vs_tok     = take.( :VS )
    team2_tok  = take.( :TEAM )

    unless team1_tok && vs_tok && team2_tok
      error( "malformed match line - expected TEAM VS TEAM", q.first || toks.first )
      return
    end

    score_tok  = take.( :SCORE, :SCORE_FULL )
    geo_tok    = take.( :GEO )
    status_tok = take.( :STATUS )
    take.( :END )

    unless q.empty?
      error( "unexpected #{q.first.type} in match line", q.first )
      return
    end

    date = @date
    if date_tok
      date = to_date( date_tok )
      return  unless date            # error already reported
      @date = date                   # carries forward
    end

    @matches << Match.new( line:     team1_tok.line,
                           headings: @headings.compact,
                           round:    @round,
                           date:     date,
                           time:     time_tok ? format( '%02d:%02d', time_tok.value[:h], time_tok.value[:m] ) : nil,
                           team1:    team1_tok.value,
                           team2:    team2_tok.value,
                           score:    score_tok ? to_score( score_tok ) : nil,
                           geo:      geo_tok&.value,
                           status:   status_tok&.value )
  end


  ## :SCORE      => [2, 1]                        (plain score, taken as full-time)
  ## :SCORE_FULL => { ft:, ht:, et:, p: }  (any subset)
  def to_score( tok )
    if tok.type == :SCORE
      Score.new( ft: tok.value )
    else
      h = tok.value
      Score.new( ft: h[:ft], ht: h[:ht], et: h[:et], p: h[:p] )
    end
  end


  def to_date( tok )
    h = tok.value      # { y:, m:, d: }
    if Date.valid_date?( h[:y], h[:m], h[:d] )
      Date.new( h[:y], h[:m], h[:d] )
    else
      error( "invalid date #{format('%04d-%02d-%02d', h[:y], h[:m], h[:d])}", tok )
      nil
    end
  end


  def error( msg, tok )
    @errors << Diag.new( msg: msg, line: tok.line, col: tok.col )
    nil
  end

end  ## class NanoParser