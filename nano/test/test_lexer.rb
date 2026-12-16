## to run use:
##   $ ruby test/test_lexer.rb


require 'minitest/autorun'

require_relative '../lib/lexer'


class TestNanoLexer < Minitest::Test

  def lex( txt )
    lexer = Nano::Lexer.new( txt )
    [lexer.tokenize, lexer.errors]
  end

  def tv( toks )  toks.map { |t| [t.type, t.value] };  end

  TEAMS = [[:TEAM, 'Arsenal'], [:VS, nil], [:TEAM, 'Chelsea']]

=begin
Input	Expected
1-1	Generic
12-10	Generic
2-2 aet	ET
2-2 AET	ET
2-2 a.e.t.	ET
2-2 aet (1-1)	ET + FT
2-2 aet (1-1, 0-0)	ET + FT + HT
2-2 aet, 5-4 pen	ET + PEN
1-1 (0-0), 4-3 pen	FT + HT + PEN
4-3p	PEN
4-3 penny	Invalid
12-133	Invalid
=end

  def test_score_full
    {
      '2-1 (1-0)'                   => { ft: [2,1], ht: [1,0] },
      '1-1 aet'                     => { et: [1,1] },
      '2-2 AET'                     => { et: [2,2] },
      '2-2 a.e.t.'                  => { et: [2,2] },
      '2-2 aet (1-1)'               => { et: [2,2], ft: [1,1] },
      '2-2 aet (1-1, 0-0)'          => { et: [2,2], ft: [1,1], ht: [0,0] },
      '2-2 aet, 5-4 pen'            => { et: [2,2], p: [5,4] },
      '2-2 aet (1-1, 0-0), 5-4 pen' => { et: [2,2], ft: [1,1], ht: [0,0], p: [5,4] },
      '1-1, 3-4 pen'                => { ft: [1,1], p: [3,4] },
      '1-1 (0-0), 3-4 pens'         => { ft: [1,1], ht: [0,0], p: [3,4] },
      '3-4 pen'                     => { p: [3,4] },
    }.each do |txt, expected|
      toks, errors = lex( "Arsenal v Chelsea #{txt}" )
      assert_empty errors, txt
      assert_equal TEAMS + [[:SCORE_FULL, expected], [:END, nil]], tv( toks ), txt
    end
  end

  def test_score
    {
      '2-1'                         => [2,1],
      '10-0'                        => [10,0],
    }.each do |txt, expected|
      toks, errors = lex( "Arsenal v Chelsea #{txt}" )
      assert_empty errors, txt
      assert_equal TEAMS + [[:SCORE, expected], [:END, nil]], tv( toks ), txt
    end
  end
end