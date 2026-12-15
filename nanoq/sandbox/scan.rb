
# SimpleScanner (StringScanner) replacement
#      uses "standard" ruby matchdata
#      and uses char pos (by default) not byte pos


class SimpleScanner


  attr_reader :string, :pos, :last_match

  def initialize(string)
    @string     = string
    @pos        = 0
    @last_match = nil

    @patterns   = {}
  end


  # Matches the pattern strictly at the current position and advances @pos
  def scan(pattern)
    match = _match(pattern)
    return nil unless match

    @last_match = match
    @pos += match[0].length
    match[0]
  end

  # Looks ahead at the current position without advancing @pos
  def check(pattern)
    match = _match(pattern)
    @last_match = match
    match ? match[0] : nil
  end

  # Advances @pos without returning the matched string (useful for whitespace)
  def skip(pattern)
    matched_str = scan(pattern)
    matched_str ? matched_str.length : nil
  end

  # Delegate MatchData-style helpers directly to @last_match
  def [](index)
    @last_match&.[](index)
  end

  def captures
    @last_match&.captures || []
  end

  def named_captures
    @last_match&.named_captures || {}
  end

  def matched
    @last_match&.[](0)
  end

  def matched?
    !@last_match.nil?
  end

  def eos?
    @pos >= @string.length
  end

  def rest
    @string[@pos..] || ""
  end

  def reset
    @pos = 0
    @last_match = nil
    self
  end



  private

  # Uses \G anchor so the regex only succeeds at the exact @pos offset
  def _match(pattern)
    anchored = @patterns[pattern] ||= Regexp.new(
                                        "\\G(?:#{pattern.source})",
                                         pattern.options
                                       )
    anchored.match(@string, @pos)
  end
end
