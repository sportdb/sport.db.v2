require 'minitest/autorun'
require_relative 'lexer'

class TestNanoLexer < Minitest::Test

  def lex( txt )
    lexer = NanoLexer.new( txt )
    [lexer.tokenize, lexer.errors]
  end

  def tv( toks )  toks.map { |t| [t.type, t.value] };  end

  TEAMS = [[:TEAM, 'Arsenal'], [:VS, nil], [:TEAM, 'Chelsea']]


  def test_simple_match
    toks, errors = lex( 'Arsenal v Chelsea' )
    assert_empty errors
    assert_equal TEAMS + [[:END, nil]], tv( toks )
  end

  def test_scores
    {
      '2-1'                         => { ft: [2,1] },
      '10-0'                        => { ft: [10,0] },
      '2–1'                         => { ft: [2,1] },                    # en dash
      '2-1 (1-0)'                   => { ft: [2,1], ht: [1,0] },
      '1-1 aet'                     => { et: [1,1] },
      '2-2 AET'                     => { et: [2,2] },
      '2-2 a.e.t.'                  => { et: [2,2] },
      '2-2 aet (1-1)'               => { et: [2,2], ft: [1,1] },
      '2-2 aet (1-1, 0-0)'          => { et: [2,2], ft: [1,1], ht: [0,0] },
      '2-2 aet, 5-4 pen'            => { et: [2,2], p: [5,4] },
      ## regression - the old lexer lost ft and ht here:
      '2-2 aet (1-1, 0-0), 5-4 pen' => { et: [2,2], ft: [1,1], ht: [0,0], p: [5,4] },
      '1-1, 3-4 pen'                => { ft: [1,1], p: [3,4] },
      '1-1 (0-0), 3-4 pens'         => { ft: [1,1], ht: [0,0], p: [3,4] },
      '3-4 pen'                     => { p: [3,4] },
    }.each do |txt, expected|
      toks, errors = lex( "Arsenal v Chelsea #{txt}" )
      assert_empty errors, txt
      assert_equal TEAMS + [[:SCORE, expected], [:END, nil]], tv( toks ), txt
    end
  end

  def test_date_and_time
    toks, errors = lex( '2025-08-15 20:00 Arsenal v Chelsea' )
    assert_empty errors
    assert_equal [[:DATE, {y: 2025, m: 8, d: 15}], [:TIME, {h: 20, m: 0}]] + TEAMS + [[:END, nil]], tv( toks )
  end

  def test_geo_and_status
    toks, errors = lex( 'Arsenal v Chelsea 2-1  @ Camp Nou, Barcelona  [awarded]' )
    assert_empty errors
    assert_equal TEAMS + [[:SCORE, {ft: [2,1]}], [:GEO, ['Camp Nou', 'Barcelona']],
                          [:STATUS, 'awarded'], [:END, nil]], tv( toks )
  end

  def test_geo_without_score
    toks, _ = lex( 'Arsenal v Chelsea @ Emirates' )
    assert_equal TEAMS + [[:GEO, ['Emirates']], [:END, nil]], tv( toks )
  end

  def test_team_names
    toks, errors = lex( '20:45  FC Barcelona        v Atlético   Madrid   1-1' )   # padding + double space
    assert_empty errors
    assert_equal ['FC Barcelona', 'Atlético Madrid'], toks.select { |t| t.type == :TEAM }.map( &:value )

    toks, errors = lex( 'Barcelona (W) v Real Madrid (W) 2-1' )
    assert_empty errors
    assert_equal ['Barcelona (W)', 'Real Madrid (W)'], toks.select { |t| t.type == :TEAM }.map( &:value )
  end

  def test_columns_are_characters_not_bytes
    toks, _ = lex( 'Atlético v Chelsea 2-1' )
    assert_equal [[:TEAM, 1], [:VS, 10], [:TEAM, 12], [:SCORE, 20], [:END, 23]],
                 toks.map { |t| [t.type, t.col] }
  end

  def test_tabs_work_like_spaces
    toks, errors = lex( "\tArsenal\tv\tChelsea\t2-1" )
    assert_empty errors
    assert_equal TEAMS + [[:SCORE, {ft: [2,1]}], [:END, nil]], tv( toks )
  end

  ## ---- headings, rounds, dates

  def test_headings
    {
      '= Champions League'   => [:H1, 'Champions League'],
      '=Foo='                => [:H1, 'Foo'],
      '  == Group A =='      => [:H2, 'Group A'],
      '====== Deep'          => [:H6, 'Deep'],
      '= Group #1 ='         => [:H1, 'Group #1'],       # # without following space is no comment
    }.each do |txt, expected|
      toks, errors = lex( txt )
      assert_empty errors, txt
      assert_equal [expected], tv( toks ), txt
    end
  end

  def test_malformed_headings
    ['====', '=======x', '='].each do |txt|
      toks, errors = lex( txt )
      assert_equal 1, errors.size, txt
      assert_equal [[:ERROR, txt]], tv( toks ), txt
    end
  end

  def test_round_header
    {
      '▪ Round 1 ▪▪▪'                  => 'Round 1',
      '▪Round 1'                        => 'Round 1',
      '▪ Quarter-finals - 1st Leg'      => 'Quarter-finals - 1st Leg',
    }.each do |txt, expected|
      toks, errors = lex( txt )
      assert_empty errors, txt
      assert_equal [[:ROUND_HEADER, expected]], tv( toks ), txt
    end
  end

  def test_malformed_round_header
    toks, errors = lex( '▪ Round 1: Group A' )
    assert_equal 1, errors.size
    assert_equal [:ERROR], toks.map( &:type )
  end

  def test_date_header
    toks, errors = lex( '  2024-04-01  ' )
    assert_empty errors
    assert_equal [[:DATE_HEADER, {y: 2024, m: 4, d: 1}]], tv( toks )
    assert_equal 3, toks.first.col
  end

  ## ---- comments and blanks

  def test_comments
    toks, errors = lex( "# comment\n   ## another\nArsenal v Chelsea   # trailing\nLiverpool v Everton ## x" )
    assert_empty errors
    assert_equal [3, 3, 3, 3, 4, 4, 4, 4], toks.map( &:line )       # no tokens for comment lines
    assert_equal 'Chelsea', toks[2].value
    assert_equal 'Everton', toks[6].value
  end

  def test_blank_lines
    toks, _ = lex( "Arsenal v Chelsea\n\n   \nLiverpool v Everton" )
    assert_equal [[1, :TEAM], [1, :VS], [1, :TEAM], [1, :END], [2, :BLANK], [3, :BLANK],
                  [4, :TEAM], [4, :VS], [4, :TEAM], [4, :END]], toks.map { |t| [t.line, t.type] }
  end

  ## ---- errors - a broken line is exactly ONE :ERROR token (never half a line)

  def test_error_replaces_whole_line
    {
      'Arsenal Chelsea'                 => /'v'/,               # missing v
      '25:00 Arsenal v Chelsea'         => /time/,
      '1 v 2'                           => /letter/,
      'Arsenal v Chelsea 2-1 (1-0'      => /unexpected/,
      'Arsenal v Chelsea []'            => /empty status/,
      'Arsenal v Chelsea 2-1 (1-0, 0-0)' => /unexpected/,       # 2 pairs only with aet
    }.each do |txt, pattern|
      toks, errors = lex( txt )
      assert_equal [[:ERROR, txt]], tv( toks ), txt
      assert_equal 1, errors.size, txt
      assert_match pattern, errors.first.msg, txt
      assert_equal 1, errors.first.line
    end
  end

  def test_error_column
    _, errors = lex( 'Arsenal v Chelsea 2-1 (1-0' )
    assert_equal 23, errors.first.col
  end

  def test_error_does_not_affect_other_lines
    toks, errors = lex( "Arsenal Chelsea\nLiverpool v Everton" )
    assert_equal 1, errors.size
    assert_equal [[1, :ERROR], [2, :TEAM], [2, :VS], [2, :TEAM], [2, :END]], toks.map { |t| [t.line, t.type] }
  end

  ## ---- input quirks

  def test_crlf_and_no_trailing_newline
    toks, errors = lex( "Arsenal v Chelsea\r\nLiverpool v Everton" )
    assert_empty errors
    assert_equal 8, toks.size
  end

  def test_bom
    toks, _ = lex( "\uFEFFArsenal v Chelsea" )
    assert_equal [:TEAM, 'Arsenal', 1], [toks[0].type, toks[0].value, toks[0].col]
  end

  def test_nonbreaking_space
    toks, errors = lex( "Arsenal\u00A0v\u00A0Chelsea" )
    assert_empty errors
    assert_equal TEAMS + [[:END, nil]], tv( toks )
  end

  def test_empty_input
    toks, errors = lex( '' )
    assert_empty toks
    assert_empty errors
  end

  def test_invalid_utf8_does_not_raise
    _, errors = lex( "Arsenal v Chelsea \xFF".b )
    assert_equal 1, errors.size
  end

  def test_tokenize_twice_is_stable
    lexer = NanoLexer.new( 'Arsenal v Chelsea' )
    assert_equal lexer.tokenize.size, lexer.tokenize.size
  end
end