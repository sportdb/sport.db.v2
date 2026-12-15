require 'minitest/autorun'
require_relative 'parser'

## hand-built tokens (so the parser is tested independently of the lexer)
Tok = Struct.new(:type, :value, :line, :col, keyword_init: true)

class TestNanoParser < Minitest::Test

  ## t(3, [:TEAM, "Arsenal"], [:VS], ...)  => tokens for line 3
  def t( line, *specs )
    specs.map { |type, value| Tok.new(type: type, value: value, line: line, col: 1) }
  end

  def parse( *lines, lexer_errors: [] )
    parser  = NanoParser.new( lines.flatten, lexer_errors: lexer_errors )
    matches = parser.parse
    [matches, parser.errors]
  end

  def basic( line, score: nil )
    t( line, [:TEAM, 'Arsenal'], [:VS], [:TEAM, 'Chelsea'], *score, [:END] )
  end


  def test_simple_match
    matches, errors = parse( basic(1) )
    assert_empty errors
    m = matches.first
    assert_equal 'Arsenal', m.team1
    assert_equal 'Chelsea', m.team2
    assert_nil m.score
    assert_nil m.date
    assert_nil m.time
    assert_equal [], m.headings
    assert_equal 1, m.line
  end

  def test_basic_score_is_fulltime
    matches, _ = parse( basic(1, score: [[:SCORE, [2, 1]]]) )
    s = matches.first.score
    assert_equal [2, 1], s.ft
    refute s.aet?
    refute s.pen?
    assert_equal [2, 1], s.result
  end

  def test_full_score_aet_pen
    full = { et: [2, 2], ft: [1, 1], ht: [0, 0], p: [5, 4] }
    matches, _ = parse( basic(1, score: [[:SCORE_FULL, full]]) )
    s = matches.first.score
    assert s.aet?
    assert s.pen?
    assert_equal [2, 2], s.result
    assert_equal [1, 1], s.ft
    assert_equal [0, 0], s.ht
    assert_equal [5, 4], s.p
  end

  def test_date_and_time
    toks = t( 1, [:DATE, {y: 2025, m: 8, d: 15}], [:TIME, {h: 9, m: 5}],
                 [:TEAM, 'A'], [:VS], [:TEAM, 'B'], [:END] )
    m, _ = parse( toks )
    assert_equal Date.new(2025, 8, 15), m.first.date
    assert_equal '09:05', m.first.time
  end

  def test_date_header_applies_to_following_matches
    matches, errors = parse(
      t( 1, [:DATE_HEADER, {y: 2024, m: 4, d: 1}] ),
      t( 2, [:TIME, {h: 20, m: 45}], [:TEAM, 'A'], [:VS], [:TEAM, 'B'], [:END] ),
      t( 3, [:TEAM, 'C'], [:VS], [:TEAM, 'D'], [:END] ),
      t( 4, [:DATE_HEADER, {y: 2024, m: 4, d: 2}] ),
      t( 5, [:TEAM, 'E'], [:VS], [:TEAM, 'F'], [:END] ))
    assert_empty errors
    assert_equal [Date.new(2024,4,1), Date.new(2024,4,1), Date.new(2024,4,2)],
                 matches.map(&:date)
    assert_equal ['20:45', nil, nil], matches.map(&:time)   # time is never inherited
  end

  def test_inline_date_carries_forward
    matches, _ = parse(
      t( 1, [:DATE, {y: 2024, m: 4, d: 1}], [:TEAM, 'A'], [:VS], [:TEAM, 'B'], [:END] ),
      t( 2, [:TEAM, 'C'], [:VS], [:TEAM, 'D'], [:END] ))
    assert_equal [Date.new(2024,4,1)]*2, matches.map(&:date)
  end

  def test_headings_stack_and_round
    matches, _ = parse(
      t( 1, [:H1, 'Champions League'] ),
      t( 2, [:H2, 'Group A'] ),
      t( 3, [:ROUND_HEADER, 'Matchday 1'] ),
      basic( 4 ),
      t( 5, [:H2, 'Group B'] ),
      basic( 6 ),
      t( 7, [:H1, 'Europa League'] ),
      basic( 8 ))
    assert_equal [['Champions League', 'Group A'], ['Champions League', 'Group B'], ['Europa League']],
                 matches.map(&:headings)
    assert_equal ['Matchday 1', nil, nil], matches.map(&:round)   # headings reset the round
  end

  def test_skipped_heading_level
    matches, _ = parse( t(1, [:H3, 'Deep']), basic(2) )
    assert_equal ['Deep'], matches.first.headings
  end

  def test_geo_and_status
    toks = t( 1, [:TEAM, 'A'], [:VS], [:TEAM, 'B'], [:SCORE, [3, 0]],
                 [:GEO, ['Camp Nou', 'Barcelona']], [:STATUS, 'awarded'], [:END] )
    m, _ = parse( toks )
    assert_equal ['Camp Nou', 'Barcelona'], m.first.geo
    assert_equal 'awarded', m.first.status
  end

  def test_blank_lines_ignored
    matches, errors = parse( t(1, [:BLANK]), basic(2), t(3, [:BLANK]) )
    assert_equal 1, matches.size
    assert_empty errors
  end

  def test_invalid_inline_date_skips_match
    toks = t( 1, [:DATE, {y: 2025, m: 13, d: 45}], [:TEAM, 'A'], [:VS], [:TEAM, 'B'], [:END] )
    matches, errors = parse( toks )
    assert_empty matches
    assert_equal 1, errors.size
    assert_match(/invalid date/, errors.first.msg)
  end

  def test_invalid_date_header_clears_date
    matches, errors = parse(
      t( 1, [:DATE_HEADER, {y: 2024, m: 4, d: 1}] ),
      t( 2, [:DATE_HEADER, {y: 2024, m: 2, d: 31}] ),
      basic( 3 ))
    assert_equal 1, errors.size
    assert_nil matches.first.date     # NOT the stale 2024-04-01
  end

  def test_incomplete_line_is_reported_unless_lexer_already_did
    broken = t( 1, [:TEAM, 'A'], [:VS] )     # no :END
    _, errors = parse( broken )
    assert_equal 1, errors.size

    _, errors = parse( broken, lexer_errors: [NanoParser::Diag.new(msg: 'x', line: 1, col: 1)] )
    assert_empty errors
  end

  def test_broken_line_does_not_affect_next_line
    matches, _ = parse( t(1, [:TEAM, 'A']), basic(2) )
    assert_equal 1, matches.size
    assert_equal 2, matches.first.line
  end

  def test_unexpected_token_order
    toks = t( 1, [:TEAM, 'A'], [:VS], [:TEAM, 'B'], [:STATUS, 'postponed'], [:SCORE, [1, 0]], [:END] )
    matches, errors = parse( toks )
    assert_empty matches
    assert_match(/unexpected SCORE/, errors.first.msg)
  end

  def test_missing_vs
    toks = t( 1, [:TEAM, 'A'], [:TEAM, 'B'], [:END] )
    matches, errors = parse( toks )
    assert_empty matches
    assert_match(/malformed/, errors.first.msg)
  end

  def test_error_token_is_skipped_silently
    matches, errors = parse( t(1, [:ERROR, 'Arsenal Chelsea']), basic(2) )
    assert_equal 1, matches.size
    assert_empty errors          # the lexer already reported it
  end

  def test_score_token_with_hash_value
    matches, _ = parse( basic(1, score: [[:SCORE, { et: [2, 2], ft: [1, 1], p: [5, 4] }]]) )
    s = matches.first.score
    assert_equal [1, 1], s.ft
    assert_nil s.ht
    assert s.aet?
    assert s.pen?
  end

  def test_empty_input
    matches, errors = parse()
    assert_empty matches
    assert_empty errors
  end
end