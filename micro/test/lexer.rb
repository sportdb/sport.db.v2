##  to run use:
##   $ ruby test/lexer.rb


require_relative 'helper'


name = ARGV[0] || 'england.txt'
fullpath = find_file( name, path: ['./samples-micro'])
src =  read_text( fullpath )



lexer = Micro::Lexer.new(src)
last_line = 1
lexer.tokenize.each do |t|
    puts  if last_line != t.line    ## (auto-)add blank line separator

    puts "#{t.line}@#{t.col}  #{t}"
    last_line = t.line
end

puts "#{lexer.errors.size} error(s):"
pp lexer.errors

puts "bye"
