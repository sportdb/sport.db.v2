##
## to run use:
##    $ ruby sandbox/hello.rb


require_relative '../lib/fbtxt-nano'



lexer = Nano::Lexer.new( "= Premier League\n2026-08-15\nArsenal v Chelsea 2-1\n" )
lexer.tokenize

pp lexer.tokens
pp lexer.errors

puts "---"


parser = Nano::Parser.new( "= Premier League\n2026-08-15\nArsenal v Chelsea 2-1\n" )
parser.parse

pp parser.title
pp parser.matches
pp parser.errors


puts "bye"