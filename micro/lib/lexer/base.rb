

module Micro


  ## (shared) error/warn (diagnostic) message
  Diag = Struct.new(:msg,
                    :line,
                    :col,
                    keyword_init: true ) do
    def to_s
      "line #{line}, col #{col}: #{msg}"
    end
  end



  class Token
    attr_reader :type, :value, :line, :col
    def initialize( type,
                      value: nil, line: nil, col: nil )
        @type  = type
        @value = value
        @line  = line
        @col   = col
    end

    def to_s
      ## e.g.
      ##       BLANK
      ##       VS
      ##     -or-
      ##       H1("World Cup")
      ##       ROUND_HEADER("Final")
      ##       TEAM("Spain")
      ##       DATE_HEADER({:m=>7, :d=>19, :wday=>7})
      ##       TIME({:h=>15, :m=>0})
      ##       SCORE_FULL({:et=>[1, 0], :ft=>[0, 0], :ht=>[0, 0]})
      ##       GEO(["New York/New Jersey"])
      ##         etc.

      value.nil? ?  type.to_s : "#{type}(#{value.inspect})"
    end
  end  # class Token





end # module Micro