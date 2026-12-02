
require_relative 'lexer'


pp NanoLexer::HEADING_RE


pp NanoLexer::HEADING_RE.match( "==")
#=> nil
pp NanoLexer::HEADING_RE.match( "== ")
#=> nil
pp NanoLexer::HEADING_RE.match( "== ==")
#=> nil
pp NanoLexer::HEADING_RE.match( "== H ")
#=> #<MatchData "== H " heading_marker:"==" heading:"H">
pp NanoLexer::HEADING_RE.match( "==  H  ==")
#=> #<MatchData "==  H  ==" heading_marker:"==" heading:"H">

pp NanoLexer::HOME_RE.match( "FC Barcelona        v Atlético Madrid")


puts "bye"