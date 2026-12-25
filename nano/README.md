# fbtxt-nano - football.txt, the nano edition - (reference) lexer, parser & more



for the football.txt format, the nano edition,
see the official docu / spec @ <https://openfootball.github.io/spec/nano>



## Usage

### Lexer

``` ruby
lexer = Nano::Lexer.new( "= Premier League\n2026-08-15\nArsenal v Chelsea 2-1\n" )
lexer.tokenize

pp lexer.tokens
pp lexer.errors
```

resulting in:

```
[#<Nano::Token @col=1, @line=1, @type=:H1, @value="Premier League">,
 #<Nano::Token @col=1, @line=2, @type=:DATE_HEADER, @value={:y=>2026, :m=>8, :d=>15}>,
 #<Nano::Token @col=1, @line=3, @type=:TEAM, @value="Arsenal">,
 #<Nano::Token @col=9, @line=3, @type=:VS, @value=nil>,
 #<Nano::Token @col=11, @line=3, @type=:TEAM, @value="Chelsea">,
 #<Nano::Token @col=19, @line=3, @type=:SCORE, @value=[2, 1]>,
 #<Nano::Token @col=22, @line=3, @type=:END, @value=nil>]
[]
```


### Parser

``` ruby
parser = Nano::Parser.new( "= Premier League\n2026-08-15\nArsenal v Chelsea 2-1\n" )
parser.parse

pp parser.title
pp parser.matches
pp parser.errors
```

resulting in:

```
"Premier League"
[#<struct Nano::Match
  sects=[],
  round=nil,
  date=#<Date: 2026-08-15>,
  time=nil,
  team1="Arsenal",
  team2="Chelsea",
  score=#<struct Nano::Score result=[2, 1]>,
  geo=nil,
  status=nil>]
[]
```



## Questions? Comments?

Yes, you can. More than welcome.
See [Help & Support »](https://github.com/openfootball/help)
