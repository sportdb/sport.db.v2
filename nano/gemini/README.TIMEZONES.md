Handling timezones in sports schedules is notoriously tricky because kickoffs are almost always published in local stadium time, while tournaments like the World Cup or UEFA competitions span multiple timezones (and Daylight Saving Time boundaries).
In MicroFootball.TXT, the cleanest way to handle this without cluttering every line is a Cascading Timezone Model using UTC offsets (+02:00, -05:00) rather than ambiguous abbreviations like EST or CET.

1. Why Numeric UTC Offsets Beat Abbreviations

• Avoid collisions: CST can mean Central Standard Time (North America), China Standard Time, or Cuba Standard Time. IST can mean India, Ireland, or Israel.
• No external database required: A parser can convert 2026-06-14 + 21:00 + +02:00 into an exact UTC timestamp using Ruby’s standard Time.new or DateTime.iso8601 without needing an IANA tzinfo lookup table.
• Preserves local kickoff time: Storing 21:00 alongside +02:00 keeps the human-readable local stadium time intact while making global sorting effortless.

2. Three-Level Cascading Syntax

Just like dates and venues, you can set a default timezone at the file or date level, and override it inline when a match happens in a different zone.

Level 1: File / Header Default (Single-Timezone Leagues)

For domestic leagues or single-country tournaments, declare the timezone once at the top of the file using a Timezone:: directive (or UTC offset header). Every match inherits it automatically.
text
# German Bundesliga 2026/27
Timezone:: +02:00

[2026-08-22]
  15:30  Bayern München   3-0   RB Leipzig
  18:30  Borussia Dortmund   2-1   Bayer Leverkusen
Use code with caution.

Level 2: Date-Line Offset (Daylight Saving Transitions)

When a domestic season crosses a Daylight Saving Time (DST) switch (e.g., Europe shifting from +02:00 to +01:00 in late October), attach the new offset directly to the date header.
text
[2026-10-24 +02:00]
  15:30  SC Freiburg   1-1   VfB Stuttgart

[2026-11-01 +01:00]
  15:30  Eintracht Frankfurt   2-0   Werder Bremen
Use code with caution.

Level 3: Inline Kickoff Offset (Multi-Timezone Tournaments)

For tournaments spanning multiple timezones (such as the 2026 World Cup across North America or UEFA Champions League away trips from Lisbon +00:00 to Almaty +05:00), attach the UTC offset directly to the kickoff time without spaces.
text
▪ Group Stage

[2026-06-15]
  15:00-04:00  Spain {ESP}   2-1   Uruguay {URU}   @ Hard Rock Stadium, Miami
  18:00-05:00  Argentina {ARG}   3-0   Canada {CAN}   @ AT&T Stadium, Dallas
  21:00-07:00  Mexico {MEX}   1-1   South Korea {KOR}   @ SoFi Stadium, Los Angeles
Use code with caution.

3. Summary of Timezone Rules


Scope	Syntax	Example	Behavior
File / Block	Timezone:: ±HH:MM	Timezone:: +01:00	Sets baseline offset for all following matches
Date Header	[YYYY-MM-DD ±HH:MM]	[2026-11-01 +01:00]	Overrides file offset for that date onward
Match Line	HH:MM±HH:MM	21:00-07:00	Overrides offset for that single match only
UTC / Zulu	HH:MMZ or +00:00	20:00Z	Explicit UTC kickoff


4. Updating the Ruby Micro-Parser

Ruby’s built-in Time.new accepts a UTC offset string directly as its last argument, making ISO-8601 timestamp construction trivial:
ruby
# 1. Track default offset in parser state:
current_tz = "+00:00"

# Inside your line loop:
if line.start_with?('Timezone::')
  current_tz = line.delete_prefix('Timezone::').strip
elsif line.match?(/^\[(\d{4}-\d{2}-\d{2})(?:\s+([+-]\d{2}:\d{2}|Z))?\]$/)
  current_date = $1
  current_tz   = $2 if $2
end

# 2. Parse time token (e.g., "21:00" or "21:00-07:00" or "20:00Z"):
def parse_kickoff(date_str, time_col, fallback_tz)
  return nil unless date_str && time_col

  if time_col =~ /^(\d{2}:\d{2})([+-]\d{2}:\d{2}|Z)?$/
    local_time = $1
    offset     = $2 || fallback_tz
    offset     = "+00:00" if offset == "Z"

    # Returns a timezone-aware Ruby Time object
    Time.new("#{date_str} #{local_time}:00 #{offset}")
  end
end
Use code with caution.
With this setup, calling match.kickoff_at returns a native Ruby Time object that preserves the exact local stadium hour (match.kickoff_at.hour #=> 21) while allowing accurate chronological sorting across continents (matches.sort_by(&:kickoff_at)).
Would you like to see how to put all of these pieces together into a complete, self-contained Ruby parser gem/script, or would you like to design a serialization/writer that formats Ruby Match objects back out into clean, aligned MicroFootball.TXT?
