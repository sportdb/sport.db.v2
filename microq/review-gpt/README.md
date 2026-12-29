
One refinement: protect the next record
There is one additional helper I'd include in the final implementation.

When parsing multiline metadata, we must not accidentally consume a following blank line, comment, heading or round/date header.


``` ruby
  def next_line_is_boundary?
    pos        = @ss.pos
    old_lineno = @lineno
    old_start  = @line_start

    scan_newline
    line = current_line.rstrip

    @ss.pos = pos
    @lineno = old_lineno
    @line_start = old_start

    return true if line.empty?
    return true if line.match?(START_COMMENT_RE)
    return true if line.lstrip.start_with?('=')

    return true if ROUND_DATE_HEADER_RE.match?(line)
    return true if ROUND_HEADER_RE.match?(line)
    return true if DATE_HEADER_RE.match?(line)

    false
  end
```

Then replace this part in lex_match_metadata:

``` ruby
if at_eol?
  break unless scan_newline
  skip_spaces
end

## with

if at_eol?
  break if next_line_is_boundary?
  break unless scan_newline

  skip_spaces
end
```


```
document       = { document_item } ;

document_item  = heading
               | round_section
               | date_section
               | match
               | comment
               | blank ;

round_section  = round_header, { date_section | match } ;

date_section   = date_header, { match } ;

match          = [ match_metadata ], match_body ;

match_metadata = { date | time | geo } ;

match_body     = home_team, vs, away_team,
                 [ score ], [ geo ], [ status ] ;

status         = "[", { any_character_except_closing_bracket }, "]" ;



- or -


document         = { document_item } ;

document_item    = blank_line
                 | comment
                 | heading
                 | round_header
                 | date_header
                 | match ;

heading          = heading_line ;

round_header     = round_line ;

date_header      = date_line ;

match            = [ match_metadata ] match_body ;

match_metadata   = metadata_line ;

metadata_line    = [ date ] [ time ] [ geo ]
                 | [ time ] [ date ] [ geo ]
                 | [ geo ] [ date ] [ time ]
                 ;

match_body       = home_team, versus, away_team,
                   [ score ],
                   [ geo ],
                   [ status ] ;

status           = "[", { status_character }, "]" ;

blank_line       = whitespace, newline ;

comment          = comment_line ;

newline          = LF | CRLF ;
```
