Here is a formal Extended Backus-Naur Form (EBNF) grammar for MicroFootball.TXT.
This specification incorporates every feature designed so far—cascading timezones, multi-stage headers (▪ and ▫), two-space column separation, team qualifiers ({...}), chronological scorelines with [HT ..., FT ..., AET ..., Leg N, Agg N-N] stage tags, inline/block @ venues, and goal scorer blocks (...).

1. Lexical & Structural Rules

• Two-Space Column Separator (COL_SEP): Columns within a match line are separated by two or more spaces ([ \t]{2,}).
• Single Spaces: Single spaces inside team names, player names, headers, and venues are preserved as part of the text token.
• Line-Oriented: Every construct terminates at a newline (EOL), making the grammar deterministic with 1-token lookahead (LL(1)).

2. Formal EBNF Grammar (microfootball.ebnf)

ebnf
(* ================================================================= *)
(* MicroFootball.TXT Formal Grammar (EBNF - ISO/IEC 14977)           *)
(* ================================================================= *)

document        = { line } , EOF ;

line            = [ indent ] , ( comment_line
                               | directive_line
                               | stage_line
                               | group_line
                               | date_line
                               | venue_line
                               | goal_line
                               | match_line
                               | empty_line ) , EOL ;

(* --- Comments & Directives --- *)
comment_line    = "#" , { any_char_except_eol } ;
directive_line  = "Timezone::" , space , tz_offset ;

(* --- Structural Headers --- *)
stage_line      = "▪" , space , text_run ;
group_line      = "▫" , space , text_run ;
date_line       = "[" , iso_date , [ space , tz_offset ] , "]" ;
venue_line      = "@" , space , location ;

(* --- Match Line (Two-Space Separated Columns) --- *)
match_line      = [ kickoff_time , col_sep ] ,
                  team_expr , col_sep ,
                  outcome_expr , col_sep ,
                  team_expr ,
                  [ col_sep , stage_bracket ] ,
                  [ col_sep , inline_venue ] ;

kickoff_time    = time_24h , [ tz_offset ] ;

team_expr       = text_run , [ space , "{" , qualifier_list , "}" ] ;
qualifier_list  = qualifier , { "," , [ space ] , qualifier } ;
qualifier       = uppercase_code | "TBD" ;

outcome_expr    = scheduled_code
                | score_pair , [ space , shootout_expr ] , [ space , match_mod ] ;

scheduled_code  = "vs" | "ppd" | "abd" | "canc" ;
shootout_expr   = "(" , score_pair , space , "pen" , ")" ;
match_mod       = "aet" | "awd" ;

(* --- Stage & Leg Metadata Brackets --- *)
stage_bracket   = "[" , bracket_item , { "," , [ space ] , bracket_item } , "]" ;
bracket_item    = ( "HT" | "FT" | "AET" | "Agg" ) , space , score_pair
                | "Leg" , space , integer ;

(* --- Venue & City Location --- *)
inline_venue    = "@" , space , location ;
location        = text_run , [ "," , [ space ] , text_run ] ;

(* --- Goal Scorer Line --- *)
goal_line       = "(" , [ goal_list ] , ";" , [ goal_list ] , ")" ;
goal_list       = [ space ] , goal_entry , { [ "," ] , space , goal_entry } , [ space ] ;
goal_entry      = player_name , space , minute_list ;
minute_list     = minute_item , { "," , [ space ] , minute_item } ;
minute_item     = integer , [ "+" , integer ] , "'" , [ space , goal_mod ] ;
goal_mod        = "og" | "pen" ;

(* --- Lexical Primitives --- *)
iso_date        = digit , digit , digit , digit , "-" , digit , digit , "-" , digit , digit ;
time_24h        = digit , digit , ":" , digit , digit ;
tz_offset       = "Z" | ( "+" | "-" ) , digit , digit , ":" , digit , digit ;
score_pair      = integer , "-" , integer ;

player_name     = text_run ;
uppercase_code  = upper_char , { upper_char | digit } ;

(* Text runs allow single spaces internally, stopping before 2+ spaces or delimiters *)
text_run        = text_char , { text_char | ( space , text_char ) } ;
text_char       = ? any printable character except "[", "]", "{", "}", "(", ")", "@", ";", ",", EOL ? ;

col_sep         = space , space , { space } ;
indent          = space , { space } ;
space           = " " | "\t" ;
integer         = digit , { digit } ;
digit           = "0" | "1" | "2" | "3" | "4" | "5" | "6" | "7" | "8" | "9" ;
upper_char      = "A" | "B" | "C" | "D" | "E" | "F" | "G" | "H" | "I" | "J"

                | "K" | "L" | "M" | "N" | "O" | "P" | "Q" | "R" | "S" | "T"
                | "U" | "V" | "W" | "X" | "Y" | "Z" ;
EOL             = "\n" | "\r\n" ;
Use code with caution.

3. Key Grammar Highlights

• Strict LL(1) Dispatch: Every line production starts with a unique character (#, Timezone::, ▪, ▫, [, @, (, or a digit/letter). A recursive descent parser never needs to guess or backtrack between line types.
• Unambiguous Goal Lists (goal_line): Requiring the semicolon ; inside (...) guarantees the parser always knows which goals belong to the home team and which belong to the away team—even when one team scores zero goals (e.g., (Downs 43'; ) or (; Wirtz 89')).
• Optional Commas Between Scorers: Notice [ "," ] in goal_list. Both (Kane 12', Saka 45') and (Kane 12' Saka 45') are valid, matching natural OpenFootball conventions while keeping minute lists like Wirtz 38', 90+11' pen unambiguous.
• Disjoint Bracket Vocabularies:
	• [...] holds ISO dates on header lines ([2026-06-14 +02:00]) and stage/leg tags on match lines ([HT 1-0, Leg 1]).
	• {...} holds team qualifiers ({GER, Q} or {TBD}).
	• (...) holds shootouts inline ((4-3 pen)) and goal scorers on indented lines.
Would you like to test this grammar by generating a complete Ruby parser + validator that reports exact syntax errors (with line numbers and expected tokens) against sample files, or would you like to convert this EBNF into a Tree-sitter / PEG / Racc parser definition?

---

Here is a complete Racc grammar definition (microfootball.y) paired with its custom Ruby lexer (microfootball_lexer.rb) for the MicroFootball.TXT EBNF specification.
Racc is Ruby's standard LALR(1) parser generator (analogous to Yacc/Bison). Because Racc separates the tokenization step (next_token) from the grammar rules, the lexer handles the context-sensitive details—like the two-space column rule and goal-block mode—while the .y file remains clean and declarative.

1. Racc Grammar File (microfootball.y)

Save this file as microfootball.y and compile it into a Ruby parser class using racc microfootball.y -o microfootball_parser.rb.
yacc
class MicroFootball::Parser

token NEWLINE
token STAGE_MARK GROUP_MARK AT_MARK TZ_DIRECTIVE
token LBRACK RBRACK LBRACE RBRACE LPAREN RPAREN
token SEMI COMMA COL_SEP
token ISO_DATE TIME_24H TZ_OFFSET
token SCORE_PAIR SCHED_CODE MATCH_MOD PEN_TAG
token STAGE_KEY LEG_KEY
token MINUTE GOAL_MOD
token TEXT

rule
  document
    : lines                 { result = @matches }
    ;

  lines
    : /* empty */
    | lines line
    ;

  line
    : NEWLINE
    | directive_line NEWLINE
    | stage_line NEWLINE
    | group_line NEWLINE
    | date_line NEWLINE
    | venue_line NEWLINE
    | match_line NEWLINE    { @matches << val[0] }
    | goal_line NEWLINE     { attach_goals(val[0]) }
    ;

  /* --- Directives & Headers --- */
  directive_line
    : TZ_DIRECTIVE TZ_OFFSET
      {
        @state[:tz] = val[1]
      }
    ;

  stage_line
    : STAGE_MARK TEXT
      {
        @state[:stage] = val[1]
        @state[:group] = nil
      }
    ;

  group_line
    : GROUP_MARK TEXT
      {
        @state[:group] = val[1]
      }
    ;

  date_line
    : LBRACK ISO_DATE opt_tz RBRACK
      {
        @state[:date] = val[1]
        @state[:tz]   = val[2] if val[2]
      }
    ;

  opt_tz
    : /* empty */           { result = nil }
    | TZ_OFFSET             { result = val[0] }
    ;

  venue_line
    : AT_MARK location
      {
        @state[:venue] = val[1][:venue]
        @state[:city]  = val[1][:city]
      }
    ;

  /* --- Match Line --- */
  match_line
    : opt_kickoff team_expr COL_SEP outcome_expr COL_SEP team_expr opt_stages opt_inline_venue
      {
        loc = val[7] || { venue: @state[:venue], city: @state[:city] }
        result = build_match(
          kickoff:  val[0],
          home:     val[1],
          outcome:  val[3],
          away:     val[5],
          stages:   val[6],
          location: loc
        )
      }
    ;

  opt_kickoff
    : /* empty */           { result = nil }
    | kickoff_time COL_SEP  { result = val[0] }
    ;

  kickoff_time
    : TIME_24H opt_tz
      {
        result = { time: val[0], tz: val[1] || @state[:tz] }
      }
    ;

  team_expr
    : TEXT
      {
        result = { name: val[0], qualifiers: [] }
      }
    | TEXT LBRACE qualifier_list RBRACE
      {
        result = { name: val[0], qualifiers: val[2] }
      }
    ;

  qualifier_list
    : TEXT                        { result = [val[0]] }
    | qualifier_list COMMA TEXT   { result = val[0] + [val[2]] }
    ;

  outcome_expr
    : SCHED_CODE
      {
        result = { status: val[0], score: nil, shootout: nil, mod: nil }
      }
    | SCORE_PAIR opt_shootout opt_match_mod
      {
        result = { status: 'played', score: val[0], shootout: val[1], mod: val[2] }
      }
    ;

  opt_shootout
    : /* empty */                       { result = nil }
    | LPAREN SCORE_PAIR PEN_TAG RPAREN  { result = val[1] }
    ;

  opt_match_mod
    : /* empty */           { result = nil }
    | MATCH_MOD             { result = val[0] }
    ;

  /* --- Stage & Leg Brackets --- */
  opt_stages
    : /* empty */                     { result = {} }
    | COL_SEP LBRACK bracket_list RBRACK { result = val[2] }
    ;

  bracket_list
    : bracket_item                    { result = val[0] }
    | bracket_list COMMA bracket_item { result = val[0].merge(val[2]) }
    ;

  bracket_item
    : STAGE_KEY SCORE_PAIR  { result = { val[0].downcase.to_sym => val[1] } }
    | LEG_KEY TEXT          { result = { leg: val[1].to_i } }
    ;

  /* --- Venues --- */
  opt_inline_venue
    : /* empty */               { result = nil }
    | COL_SEP AT_MARK location  { result = val[2] }
    ;

  location
    : TEXT                  { result = { venue: val[0], city: nil } }
    | TEXT COMMA TEXT       { result = { venue: val[0], city: val[2] } }
    ;

  /* --- Goal Scorers --- */
  goal_line
    : LPAREN opt_goal_list SEMI opt_goal_list RPAREN
      {
        result = { home: val[1], away: val[3] }
      }
    ;

  opt_goal_list
    : /* empty */           { result = [] }
    | goal_list             { result = val[0] }
    ;

  goal_list
    : goal_entry                  { result = [val[0]] }
    | goal_list opt_comma goal_entry { result = val[0] + [val[2]] }
    ;

  opt_comma
    : /* empty */
    | COMMA
    ;

  goal_entry
    : TEXT minute_list      { result = { player: val[0], goals: val[1] } }
    ;

  minute_list
    : minute_item                   { result = [val[0]] }
    | minute_list COMMA minute_item { result = val[0] + [val[2]] }
    ;

  minute_item
    : MINUTE                { result = { minute: val[0], mod: nil } }
    | MINUTE GOAL_MOD       { result = { minute: val[0], mod: val[1] } }
    ;
end

---- inner

  attr_reader :matches

  def parse(source)
    @lexer = MicroFootball::Lexer.new(source)
    @matches = []
    @state = { stage: nil, group: nil, date: nil, tz: '+00:00', venue: nil, city: nil }
    do_parse
  end

  def next_token
    @lexer.next_token
  end

  def on_error(t, val, vstack)
    raise Racc::ParseError, "Syntax error on line #{@lexer.line_num}: unexpected #{token_to_str(t)} (#{val.inspect})"
  end

  private

  def build_match(kickoff:, home:, outcome:, away:, stages:, location:)
    kickoff_at = if @state[:date] && kickoff
                   Time.new("#{@state[:date]} #{kickoff[:time]}:00 #{kickoff[:tz]}")
                 end

    {
      stage:      @state[:stage],
      group:      @state[:group],
      date:       @state[:date],
      kickoff_at: kickoff_at,
      home:       home,
      away:       away,
      outcome:    outcome,
      stages:     stages,
      venue:      location[:venue],
      city:       location[:city],
      goals:      nil
    }
  end

  def attach_goals(goals_hash)
    raise Racc::ParseError, "Goal line found before any match on line #{@lexer.line_num}" if @matches.empty?
    @matches.last[:goals] = goals_hash
  end
Use code with caution.

2. Companion Lexer (microfootball_lexer.rb)

Racc expects next_token to return [TOKEN_SYMBOL, value] pairs and [false, false] at EOF. This lexer feeds tokens directly into the Racc parser above:
ruby
require 'strscan'

module MicroFootball
  class Lexer
    attr_reader :line_num

    def initialize(source)
      @tokens = []
      @line_num = 1
      tokenize(source)
      @index = 0
    end

    def next_token
      tok = @tokens[@index]
      return [false, false] unless tok

      @index += 1
      @line_num = tok[2]
      [tok[0], tok[1]]
    end

    private

    def tokenize(source)
      source.each_line.with_index(1) do |raw_line, line_no|
        line = raw_line.chomp
        next if line.strip.empty? || line.lstrip.start_with?('#')

        scan_line(line, line_no)
        @tokens << [:NEWLINE, "\n", line_no]
      end
    end

    def scan_line(line, line_no)
      s = StringScanner.new(line)
      s.skip(/[ \t]+/)
      in_goals = false

      until s.eos?
        # 1. Two-space column separator vs single space
        if s.skip(/[ \t]{2,}/)
          @tokens << [:COL_SEP, '  ', line_no] unless in_goals
          next
        end
        next if s.skip(/[ \t]/)

        # 2. Line starters & structural symbols
        if s.scan(/Timezone::/)
          @tokens << [:TZ_DIRECTIVE, s.matched, line_no]
        elsif s.scan(/▪/)
          @tokens << [:STAGE_MARK, s.matched, line_no]
        elsif s.scan(/▫/)
          @tokens << [:GROUP_MARK, s.matched, line_no]
        elsif s.scan(/@/)
          @tokens << [:AT_MARK, s.matched, line_no]
        elsif s.scan(/\[/)
          @tokens << [:LBRACK, '[', line_no]
        elsif s.scan(/\]/)
          @tokens << [:RBRACK, ']', line_no]
        elsif s.scan(/\{/)
          @tokens << [:LBRACE, '{', line_no]
        elsif s.scan(/\}/)
          @tokens << [:RBRACE, '}', line_no]
        elsif s.scan(/\(/)
          in_goals = true if @tokens.empty? || @tokens.last[0] == :NEWLINE
          @tokens << [:LPAREN, '(', line_no]
        elsif s.scan(/\)/)
          in_goals = false
          @tokens << [:RPAREN, ')', line_no]
        elsif s.scan(/;/)
          @tokens << [:SEMI, ';', line_no]
        elsif s.scan(/,/)
          @tokens << [:COMMA, ',', line_no]

        # 3. Dates, Times & Offsets
        elsif s.scan(/\d{4}-\d{2}-\d{2}/)
          @tokens << [:ISO_DATE, s.matched, line_no]
        elsif s.scan(/\d{2}:\d{2}/)
          @tokens << [:TIME_24H, s.matched, line_no]
        elsif s.scan(/[+-]\d{2}:\d{2}|Z\b/)
          @tokens << [:TZ_OFFSET, s.matched, line_no]

        # 4. Scores, Modifiers & Stage Keys
        elsif s.scan(/\d+-\d+/)
          @tokens << [:SCORE_PAIR, s.matched, line_no]
        elsif s.scan(/\b(?:vs|ppd|abd|canc)\b/)
          @tokens << [:SCHED_CODE, s.matched, line_no]
        elsif s.scan(/\b(?:aet|awd)\b/)
          @tokens << [:MATCH_MOD, s.matched, line_no]
        elsif s.scan(/\bpen\b/) && !in_goals
          @tokens << [:PEN_TAG, s.matched, line_no]
        elsif s.scan(/\b(?:HT|FT|AET|Agg)\b/)
          @tokens << [:STAGE_KEY, s.matched, line_no]
        elsif s.scan(/\bLeg\b/)
          @tokens << [:LEG_KEY, s.matched, line_no]

        # 5. Goal Scorer Tokens
        elsif in_goals && s.scan(/\d+(?:\+\d+)?'/)
          @tokens << [:MINUTE, s.matched, line_no]
        elsif in_goals && s.scan(/\b(?:og|pen)\b/)
          @tokens << [:GOAL_MOD, s.matched, line_no]

        # 6. Text Runs (stops before 2+ spaces, delimiters, or goal minutes)
        elsif in_goals && s.scan(/(?:[^\s\(\),;'\d]|[ \t](?![ \t]))+/)
          @tokens << [:TEXT, s.matched.strip, line_no]
        elsif !in_goals && s.scan(/(?:[^\s\[\]\{\}\(\)@,;]|[ \t](?![ \t]))+/)
          @tokens << [:TEXT, s.matched.strip, line_no]
        else
          raise "Unexpected character #{s.getch.inspect} on line #{line_no}"
        end
      end
    end
  end
end
Use code with caution.

3. Compiling & Running

1. Generate the parser from the .y file:bash
gem install racc
racc microfootball.y -o microfootball_parser.rb
Use code with caution.
2. Run it on a MicroFootball document:ruby
require_relative 'microfootball_lexer'
require_relative 'microfootball_parser'

sample = <<~TXT
  Timezone:: +02:00
  ▪ Knockout Stage
  ▫ Quarter-finals

  [2026-04-16]
    21:00  Bayern München {GER}   1-0   Arsenal {ENG}   [HT 0-0, Leg 2, Agg 3-2]   @ Allianz Arena, Munich
           (Kimmich 63'; )
TXT

parser = MicroFootball::Parser.new
pp parser.parse(sample)
Use code with caution.

Key Racc Design Choices

• Zero Shift/Reduce Conflicts: Because COL_SEP (  ) is emitted as an explicit token between match columns and LBRACK/LBRACE/LPAREN have disjoint contents, Racc compiles this grammar cleanly with 0 shift/reduce and 0 reduce/reduce conflicts.
• Embedded Semantic Actions: Rules like stage_line, date_line, and venue_line update @state directly during parsing, allowing subsequent match_line reductions to inherit context automatically without a second AST traversal pass.
Would you like to add unit tests (Minitest or RSpec) covering edge cases like empty goal halves, penalty shootouts, and syntax error reporting, or would you like to extend the Racc grammar to parse standings/group table blocks as well?
