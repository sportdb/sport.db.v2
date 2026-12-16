##  FIX/TODO
## - [x]  use charpos for StringScanner!!
#  - [ ]  use ERROR token or always issue END token for match line!!

#  - [ ]  make DATE and TIME regex required lookahead => space or end-of-line  (?= [ ]|$) !!!


#  - [ ]  raise LineError with fail! instead of using error()
#                     fail! will automatically add ERROR token!!!



require 'strscan'
require 'date'



module Nano

  ## (shared) error/warn (diagnostic) message
  Diag = Struct.new(:msg,
                    :line,
                    :col,
                    keyword_init: true ) do
    def to_s
      "line #{line}, col #{col}: #{msg}"
    end
  end

end # module Nano



require_relative 'lexer/token-date--names'
require_relative 'lexer/token-date'
require_relative 'lexer/token-score'
require_relative 'lexer/token-names'
require_relative 'lexer/token'

require_relative 'lexer/lexer'
