##
## to run use:
##    $ ruby sandbox/test_re.rb


require_relative '../lib/nano/lexer'


Lexer = Nano::Lexer



pp Lexer::HEADING_RE


pp Lexer::HEADING_RE.match( "==")
#=> nil
pp Lexer::HEADING_RE.match( "== ")
#=> nil
pp Lexer::HEADING_RE.match( "== ==")
#=> nil
pp Lexer::HEADING_RE.match( "== H ")
#=> #<MatchData "== H " heading_marker:"==" heading:"H">
pp Lexer::HEADING_RE.match( "==  H  ==")
#=> #<MatchData "==  H  ==" heading_marker:"==" heading:"H">

pp Lexer::HOME_RE.match( "FC Barcelona        v Atlético Madrid")


m= Lexer::SCORE_FULL_RE.match( "2-2 aet (1-1, 0-0), 5-4 pen" )
pp m
pp m.named_captures

ss = StringScanner.new( "2-2 aet (1-1, 0-0), 5-4 pen" )
pp ss.scan( Lexer::SCORE_FULL_RE )
pp ss.named_captures

##
## ha. it's a bug, see https://bugs.ruby-lang.org/issues/21288
##   note - strscan 3.1.4 gem fixed this !!!!

=begin
#<MatchData
 "2-2 aet (1-1, 0-0), 5-4 pen"
 et1:"2"
 et2:"2"
 ft1:"1"
 ft2:"1"
 ht1:"0"
 ht2:"0"
 p1:"5"
 p2:"4"
 ft1:nil
 ft2:nil
 ht1:nil
 ht2:nil>
{"et1"=>"2", "et2"=>"2", "ft1"=>"1", "ft2"=>"1", "ht1"=>"0", "ht2"=>"0", "p1"=>"5", "p2"=>"4"}
"2-2 aet (1-1, 0-0), 5-4 pen"

{"et1"=>"2", "et2"=>"2", "ft1"=>nil, "ft2"=>nil, "ht1"=>nil, "ht2"=>nil, "p1"=>"5", "p2"=>"4"}
"2-2 aet (1-1, 0-0), 5-4 pen"
=end

## ss = SimpleScanner.new( "2-2 aet (1-1, 0-0), 5-4 pen" )
## pp ss.scan( NanoLexer::SCORE_FULL_RE )
## pp ss.named_captures


puts "bye"