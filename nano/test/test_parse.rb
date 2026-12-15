## to run use:
##   $ ruby test/test_parse.rb


require 'cocos'


require_relative '../lib/nano'


  path = ARGV[0] || './test/test.txt'
  src =  read_text( path )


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
