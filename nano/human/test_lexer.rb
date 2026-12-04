require 'minitest/autorun'
require_relative 'lexer'

class TestNanoLexer < Minitest::Test

  def lex( txt )
    lexer = NanoLexer.new( txt )
    [lexer.tokenize, lexer.errors]
  end

  def tv( toks )  toks.map { |t| [t.type, t.value] };  end

  TEAMS = [[:TEAM, 'Arsenal'], [:VS, nil], [:TEAM, 'Chelsea']]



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