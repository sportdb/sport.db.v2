## to run use:
##   $ ruby test/test_parse.rb


require 'cocos'


require_relative '../lib/nano'


  name = ARGV[0] || 'test.txt'
  fullpath = find_file( name, path: ['./test.txt'])
  src =  read_text( fullpath )


  parser = Nano::Parser.new(src)
  matches = parser.parse

  puts "#{matches.size} matches(s):"
  pp matches

  puts '---'
  matches.each do |match|
    puts match.to_s
  end

  puts
  puts "#{parser.errors.size} error(s):"
  pp parser.errors

  puts "bye"
