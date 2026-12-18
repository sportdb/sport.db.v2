## to run use:
##   $ ruby test/export.rb


## test export (serialize) to json format


require 'cocos'


require_relative '../lib/parser'


  name = ARGV[0] || 'premierleague.txt'
  fullpath = find_file( name, path: ['./test.txt'])
  src =  read_text( fullpath )


  parser = Nano::Parser.new(src)
  matches = parser.parse

  puts "title => #{parser.title}"
  puts "#{matches.size} matches(s):"

  data = matches.as_json
  pp data
  ## puts "---"
  ## puts JSON.pretty_generate( data )

  puts
  puts "#{parser.errors.size} error(s):"
  pp parser.errors

  puts "bye"
