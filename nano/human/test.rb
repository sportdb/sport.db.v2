require_relative 'lexer'

  sample = <<~TXT

  # Simple fixtures
  Arsenal v Chelsea
  Liverpool v Everton

  # Scores
  Arsenal v Chelsea 2-1
  Arsenal v Chelsea 2-1 (1-0)

    = Champions League

    ▪ Quarter-finals - 1st Leg
    2024-04-01
      20:45   FC Barcelona        v Atlético Madrid    1-1  @ Camp Nou, Barcelona
      20:45   Manchester United   v Bayern München     1-1  @ Old Trafford, Manchester
    2024-04-02
      20:45   Real Madrid         v Borussia Dortmund  3-0  @ Santiago Bernabéu, Madrid

    # comment
    Arsenal v Chelsea 2-2 aet (1-1, 0-0), 5-4 pen
    2025-08-15 20:00 Arsenal v Chelsea 2-1 (1-0)
    Arsenal v Chelsea 1-1 aet
    Arsenal v Chelsea [postponed]
    Arsenal v Chelsea 3-0 [awarded]

    ## add later / to be done
    ## -- Arsenal v Chelsea 1-1, 3-4 pen
    ## -- Arsenal v Chelsea 3-4 pen
  TXT

  src = ARGV[0] ? File.read(ARGV[0]) : sample

  lexer = NanoLexer.new(src)
  lexer.tokenize.each do |t|
    puts "#{t.line}@#{t.col}  #{t}"
  end

  puts "#{lexer.errors.size} error(s):"
  pp lexer.errors

  puts "bye"


__END__

resulting in:

1@1  BLANK

3@1  TEAM("Arsenal")
3@8  VS
3@11  TEAM("Chelsea")
3@18  END

4@1  TEAM("Liverpool")
4@10  VS
4@13  TEAM("Everton")
4@20  END

5@1  BLANK

7@1  TEAM("Arsenal")
7@8  VS
7@11  TEAM("Chelsea")
7@19  SCORE([2, 1])
7@22  END

8@1  TEAM("Arsenal")
8@8  VS
8@11  TEAM("Chelsea")
8@19  SCORE_FULL({:ft=>[2, 1], :ht=>[1, 0]})
8@28  END

9@1  BLANK

10@3  H1("Champions League")

11@1  BLANK

12@3  ROUND_HEADER("Quarter-finals - 1st Leg")

13@3  DATE_HEADER({:y=>2024, :m=>4, :d=>1})

14@5  TIME({:h=>20, :m=>45})
14@13  TEAM("FC Barcelona")
14@25  VS
14@35  TEAM("Atlético Madrid")
14@55  SCORE([1, 1])
14@60  GEO(["Camp Nou", "Barcelona"])
14@81  END

15@5  TIME({:h=>20, :m=>45})
15@13  TEAM("Manchester United")
15@30  VS
15@35  TEAM("Bayern München")
15@55  SCORE([1, 1])
15@60  GEO(["Old Trafford", "Manchester"])
15@86  END

16@3  DATE_HEADER({:y=>2024, :m=>4, :d=>2})

17@5  TIME({:h=>20, :m=>45})
17@13  TEAM("Real Madrid")
17@24  VS
17@35  TEAM("Borussia Dortmund")
17@54  SCORE([3, 0])
17@59  GEO(["Santiago Bernabéu", "Madrid"])
17@87  END

18@1  BLANK

20@3  TEAM("Arsenal")
20@10  VS
20@13  TEAM("Chelsea")
20@21  SCORE_FULL({:p=>[5, 4], :et=>[2, 2]})
20@48  END

21@3  DATE({:y=>2025, :m=>8, :d=>15})
21@14  TIME({:h=>20, :m=>0})
21@20  TEAM("Arsenal")
21@27  VS
21@30  TEAM("Chelsea")
21@38  SCORE_FULL({:ft=>[2, 1], :ht=>[1, 0]})
21@47  END

22@3   TEAM("Arsenal")
22@10  VS
22@13  TEAM("Chelsea")
22@21  SCORE_FULL({:et=>[1, 1]})
22@28  END

23@3   TEAM("Arsenal")
23@10  VS
23@13  TEAM("Chelsea")
23@21  STATUS("postponed")
23@32  END

24@3   TEAM("Arsenal")
24@10  VS
24@13  TEAM("Chelsea")
24@21  SCORE([3, 0])
24@25  STATUS("awarded")
24@34  END

25@1   BLANK