module Micro
class Lexer



def self._build_names( lines )
  ## join all words together into a single string e.g.
  ##   January|Jan|February|Feb|March|Mar|April|Apr|May|June|Jun|...
  lines.map { |line| line.join('|') }.join('|')
end


def self._build_map( lines, downcase: false )
   ## note: downcase name!!!
  ## build a lookup map that maps the word to the index (line no) plus 1 e.g.
  ##  {"january" => 1,  "jan" => 1,
  ##   "february" => 2, "feb" => 2,
  ##   "march" => 3,    "mar" => 3,
  ##   "april" => 4,    "apr" => 4,
  ##   "may" => 5,
  ##   "june" => 6,     "jun" => 6, ...
  lines.each_with_index.reduce( {} ) do |h,(line,i)|
    line.each do |name|
       h[ downcase ? name.downcase : name ] = i+1
    end  ## note: start mapping with 1 (and NOT zero-based, that is, 0)
    h
  end
end



MONTH_LINES = [
  ['January',    'Jan'],
  ['February',   'Feb'],
  ['March',      'Mar'],
  ['April',      'Apr'],
  ['May'],
  ['June',       'Jun'],
  ['July',       'Jul'],
  ['August',     'Aug'],
  ['September',  'Sept',  'Sep'],
  ['October',    'Oct'],
  ['November',   'Nov'],
  ['December',   'Dec'],
]

MONTH_NAMES = _build_names( MONTH_LINES )
MONTH_MAP   = _build_map( MONTH_LINES, downcase: true )



DAY_LINES = [
  ['Monday',                       'Mon',  'Mo'],
  ['Tuesday',             'Tues',  'Tue',  'Tu'],
  ['Wednesday',                    'Wed',  'We'],
  ['Thursday',  'Thurs',  'Thur',  'Thu',  'Th'],
  ['Friday',                       'Fri',  'Fr'],
  ['Saturday',                     'Sat',  'Sa'],
  ['Sunday',                       'Sun',  'Su'],
]


DAY_NAMES = _build_names( DAY_LINES )
DAY_MAP   = _build_map( DAY_LINES, downcase: true )



# pp MONTH_NAMES
#=>
# "January|Jan|February|Feb|March|Mar|April|Apr|May|June|Jun|
#  July|Jul|August|Aug|September|Sept|Sep|October|Oct|
#  November|Nov|December|Dec"

# pp MONTH_MAP

# pp DAY_NAMES
#
# "Monday|Mon|Mo|Tuesday|Tues|Tue|Tu|Wednesday|Wed|We|
#  Thursday|Thurs|Thur|Thu|Th|Friday|Fri|Fr|
#  Saturday|Sat|Sa|Sunday|Sun|Su"

# pp DAY_MAP


end   # class Lexer
end   # module Micro
