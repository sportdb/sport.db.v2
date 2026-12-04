require 'minitest/autorun'
require_relative 'lexer'
require_relative 'parser'

class TestNanoIntegration < Minitest::Test

  SAMPLE = <<~'TXT'
    Arsenal v Chelsea
    Liverpool v Everton 2-1
    Arsenal v Chelsea 2-1 (1-0)

    = Champions League
    ▪ Quarter-finals - 1st Leg

    2024-04-01
      20:45  FC Barcelona        v Atlético Madrid     1-1  @ Camp Nou, Barcelona
      20:45  Manchester United   v Bayern München      1-1

    2024-04-02
      21:00  Real Madrid         v Borussia Dortmund   3-0  @ Santiago Bernabéu, Madrid

    # a comment
      Arsenal v Chelsea 2-2 aet (1-1, 0-0), 5-4 pen

    2025-08-15 20:00 Arsenal v Chelsea
      Liverpool v Everton 1-1 aet
      Arsenal v Chelsea [postponed]
      Arsenal v Chelsea 3-0 [awarded]

    Arsenal Chelsea   # broken line (no v)
    Arsenal v Chelsea 2-1
  TXT

  def setup
    @matches, @errors = NanoParser.parse_text( SAMPLE )
  end

  def test_counts_and_errors
    assert_equal 12, @matches.size
    assert_equal 1, @errors.size
    assert_equal 23, @errors.first.line          # reported once, by the lexer only
  end

  def test_dates_and_times
    d = Date
    assert_equal [nil, nil, nil, d.new(2024,4,1), d.new(2024,4,1), d.new(2024,4,2), d.new(2024,4,2)] +
                 [d.new(2025,8,15)] * 5,
                 @matches.map( &:date )
    assert_equal ['20:45', '20:45', '21:00', nil, '20:00'], @matches.values_at( 3, 4, 5, 6, 7 ).map( &:time )
  end

  def test_headings_and_rounds
    assert_equal [[]] * 3,                       @matches.first( 3 ).map( &:headings )
    assert_equal [['Champions League']] * 9,     @matches.last( 9 ).map( &:headings )
    assert_equal [nil] * 3,                      @matches.first( 3 ).map( &:round )
    assert_equal ['Quarter-finals - 1st Leg'] * 9, @matches.last( 9 ).map( &:round )
  end

  def test_scores
    assert_equal [2, 1], @matches[1].score.ft
    assert_equal [1, 0], @matches[2].score.ht

    s = @matches[6].score          # the aet / pen line - used to lose ft and ht
    assert_equal [2, 2], s.et
    assert_equal [1, 1], s.ft
    assert_equal [0, 0], s.ht
    assert_equal [5, 4], s.p

    assert_equal [1, 1], @matches[8].score.et
    assert_nil @matches[9].score
  end

  def test_teams_geo_status_lines
    assert_equal 'Bayern München', @matches[4].team2
    assert_equal ['Camp Nou', 'Barcelona'], @matches[3].geo
    assert_equal ['Santiago Bernabéu', 'Madrid'], @matches[5].geo
    assert_equal 'postponed', @matches[9].status
    assert_equal 'awarded',   @matches[10].status
    assert_equal 24, @matches[11].line           # the match after the broken line is fine
  end
end