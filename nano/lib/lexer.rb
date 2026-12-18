##  FIX/TODO
## - [x]  use charpos for StringScanner!!
#  - [ ]  use ERROR token or always issue END token for match line!!

#  - [ ]  make DATE and TIME regex required lookahead => space or end-of-line  (?= [ ]|$) !!!


#  - [ ]  raise LineError with fail! instead of using error()
#                     fail! will automatically add ERROR token!!!
#
#
#   - use SPACE_LOOKAHED  ->
##             (?= [ ]|$)
##      in date / team etc tokens!!!!!


require 'strscan'
require 'date'
require 'json'




require_relative 'lexer/base'   ## rename to common or such - why? why not?


require_relative 'lexer/token-date--names'
require_relative 'lexer/token-date'
require_relative 'lexer/token-score'
require_relative 'lexer/token-names'
require_relative 'lexer/token'

require_relative 'lexer/lexer'
