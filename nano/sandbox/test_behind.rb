require 'strscan'

s = StringScanner.new("$50", fixed_anchor: true)
s.pos = 1 # Pointer is right after "$"

pp s.scan(/(?<=\$)\d+/)
# => "50"



__END__

How fixed_anchor Works Under the Hood

By default (fixed_anchor: false), StringScanner
passes a sliced view of the string starting at s.pos to Ruby's Onigmo regex engine.
When set to true, it passes the full underlying string along with the current byte offset.



Behavior	fixed_anchor: false (Default)	fixed_anchor: true

\A (Start of string)
   Matches the current pos.
      vs
   Matches only byte index 0 of the full string.

^ (Start of line)
    Always matches the current pos, even mid-line.
       vs
    Matches only at index 0 or immediately after \n.

Lookbehinds (?<=...)
    Blind to characters before pos during scan/check/match?.
       vs
    Can see characters before pos across the entire string.
