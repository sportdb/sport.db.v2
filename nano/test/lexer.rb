## to run use:
##   $ ruby test/lexer.rb


require 'cocos'


require_relative '../lib/lexer'

  name = ARGV[0] || 'test.txt'
  fullpath = find_file( name, path: ['./test.txt'])
  src =  read_text( fullpath )



  lexer = Nano::Lexer.new(src)
  last_line = 1
  lexer.tokenize.each do |t|
    puts  if last_line != t.line    ## (auto-)add blank line separator

    puts "#{t.line}@#{t.col}  #{t}"
    last_line = t.line
  end

  puts "#{lexer.errors.size} error(s):"
  pp lexer.errors

  puts "bye"



__END__

resulting in:

1@1  BLANK
3@3  TEAM("Arsenal")
3@10  VS
3@13  TEAM("Chelsea")
3@20  END
4@3  TEAM("Liverpool")
4@12  VS
4@15  TEAM("Everton")
4@22  END
5@1  BLANK
7@3  TEAM("Arsenal")
7@10  VS
7@13  TEAM("Chelsea")
7@21  SCORE([2, 1])
7@24  END
8@3  TEAM("Arsenal")
8@10  VS
8@13  TEAM("Chelsea")
8@21  SCORE_FULL({:ft=>[2, 1], :ht=>[1, 0]})
8@30  END
9@1  BLANK
10@5  H1("Champions League")
11@1  BLANK
12@5  ROUND_HEADER("Quarter-finals - 1st Leg")
13@5  DATE_HEADER({:y=>2024, :m=>4, :d=>1})
14@7  TIME({:h=>20, :m=>45})
14@15  TEAM("FC Barcelona")
14@27  VS
14@37  TEAM("Atlético Madrid")
14@57  SCORE([1, 1])
14@62  GEO(["Camp Nou", "Barcelona"])
14@83  END
15@7  TIME({:h=>20, :m=>45})
15@15  TEAM("Manchester United")
15@32  VS
15@37  TEAM("Bayern München")
15@57  SCORE([1, 1])
15@62  GEO(["Old Trafford", "Manchester"])
15@88  END
16@5  DATE_HEADER({:y=>2024, :m=>4, :d=>2})
17@7  TIME({:h=>20, :m=>45})
17@15  TEAM("Real Madrid")
17@26  VS
17@37  TEAM("Borussia Dortmund")
17@56  SCORE([3, 0])
17@61  GEO(["Santiago Bernabéu", "Madrid"])
17@89  END
18@1  BLANK
20@5  TEAM("Arsenal")
20@12  VS
20@15  TEAM("Chelsea")
20@23  SCORE_FULL({:p=>[5, 4], :et=>[2, 2], :ft=>[1, 1], :ht=>[0, 0]})
20@50  END
21@5  TEAM("Arsenal")
21@12  VS
21@15  TEAM("Chelsea")
21@23  SCORE_FULL({:p=>[5, 4], :et=>[2, 2], :ft=>[1, 1], :ht=>[0, 0]})
21@54  END
22@1  BLANK
23@1  BLANK
24@5  DATE({:y=>2025, :m=>8, :d=>15})
24@16  TIME({:h=>20, :m=>0})
24@22  TEAM("Arsenal")
24@29  VS
24@32  TEAM("Chelsea")
24@40  SCORE_FULL({:ft=>[2, 1], :ht=>[1, 0]})
24@49  END
25@1  BLANK
26@5  TEAM("Arsenal")
26@12  VS
26@15  TEAM("Chelsea")
26@23  SCORE_FULL({:et=>[1, 1]})
26@30  END
27@5  TEAM("Arsenal")
27@12  VS
27@15  TEAM("Chelsea")
27@23  SCORE_FULL({:et=>[1, 1]})
27@30  END
28@5  TEAM("Arsenal")
28@12  VS
28@15  TEAM("Chelsea")
28@23  SCORE_FULL({:et=>[1, 1]})
28@33  END
29@1  BLANK
30@5  TEAM("Arsenal")
30@12  VS
30@15  TEAM("Chelsea")
30@23  STATUS("postponed")
30@34  END
31@5  TEAM("Arsenal")
31@12  VS
31@15  TEAM("Chelsea")
31@23  SCORE([3, 0])
31@27  STATUS("awarded")
31@36  END
32@1  BLANK
33@5  TEAM("Arsenal")
33@12  VS
33@15  TEAM("Chelsea")
33@23  SCORE_FULL({:p=>[3, 4], :ft=>[1, 1]})
33@35  END
34@5  TEAM("Arsenal")
34@12  VS
34@15  TEAM("Chelsea")
34@23  SCORE_FULL({:p=>[3, 4]})
34@30  END
35@1  BLANK
36@1  BLANK
38@1  DATE_HEADER({:y=>2026, :m=>11, :d=>15})
39@3  TIME({:h=>15, :m=>0})
39@10  TEAM("Leeds")
39@15  VS
39@18  TEAM("Everton")
39@29  STATUS("postponed -> 2026-12-02; waterlogged pitch")
39@73  END
40@3  TIME({:h=>15, :m=>0})
40@10  TEAM("Wolves")
40@16  VS
40@19  TEAM("Brentford")
40@30  SCORE_FULL({:ft=>[1, 0], :ht=>[0, 0]})
40@41  STATUS("abandoned 78' result-stands; floodlight failure")
40@90  END
41@3  TIME({:h=>15, :m=>0})
41@10  TEAM("Fulham")
41@16  VS
41@19  TEAM("Burnley")
41@30  SCORE([2, 2])
41@35  STATUS("suspended 67'; medical emergency in the stands")
41@83  END

42@3  TIME({:h=>15, :m=>0})
42@10  TEAM("Spurs")
42@15  VS
42@18  TEAM("Villa")
42@30  SCORE([3, 0])
42@35  STATUS("awarded H; played 1-2 - ineligible player")
42@78  END

43@3  TIME({:h=>15, :m=>0})
43@10  TEAM("Forest")
43@16  VS
43@19  TEAM("Bournemouth")
43@32  SCORE([3, 0])
43@37  STATUS("walkover H; away team did not travel")
43@75  END

44@3  TIME({:h=>15, :m=>0})
44@10  TEAM("Palace")
44@16  VS
44@19  TEAM("Brighton")
44@30  STATUS("cancelled")
44@41  END

45@1  DATE_HEADER({:y=>2026, :m=>11, :d=>16})

46@3  TIME({:h=>18, :m=>0})
46@10  TEAM("Fulham")
46@16  VS
46@19  TEAM("Burnley")
46@30  SCORE([3, 2])
46@35  STATUS("resumed 67'")
46@48  END

47@1  BLANK

48@1  BLANK