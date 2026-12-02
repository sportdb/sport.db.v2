# frozen_string_literal: true

require "strscan"

module Football
  module TXT
    class Lexer
      Token = Struct.new(:type, :value, :line, :col, keyword_init: true)

      Score = Struct.new(
        :score,
        :ht,
        :ft,
        :aet,
        :pen,
        keyword_init: true
      )

      Diagnostic = Struct.new(
        :message,
        :line,
        :col,
        keyword_init: true
      )

      attr_reader :tokens, :errors, :warnings

      DATE_RE = /
        \d{4}-\d{2}-\d{2} |
        \d{2}\.\d{2}\.\d{4} |
        \d{4}\/\d{2}\/\d{2}
      /x

      TIME_RE = /\d{1,2}:\d{2}/

      SCORE_PAIR_RE = /\d{1,2}\s*[-:]\s*\d{1,2}/

      SCORE_RE = /
        \(
          \s*
          #{SCORE_PAIR_RE}
          (?:
            \s*[,;]\s*
            #{SCORE_PAIR_RE}
          )?
          \s*
        \)
        |
        #{SCORE_PAIR_RE}
      /x

      STATUS_RE = /\[([^\]]*)\]/

      def initialize
        reset
      end

      def tokenize(input)
        reset

        input.each_line.with_index(1) do |line, line_number|
          lex_line(line, line_number)
        end

        tokens
      end

      private

      def reset
        @tokens = []
        @errors = []
        @warnings = []
      end

      def emit(type, value, line, col)
        tokens << Token.new(
          type: type,
          value: value,
          line: line,
          col: col
        )
      end

      def error(message, line, col)
        errors << Diagnostic.new(
          message: message,
          line: line,
          col: col
        )
      end

      def warning(message, line, col)
        warnings << Diagnostic.new(
          message: message,
          line: line,
          col: col
        )
      end

      def lex_line(raw_line, line_number)
        line = raw_line.chomp.rstrip
        return if line.empty?

        # Comment lines
        return if line.match?(/\A[ \t]*#/)

        # Heading
        if (match = /\A[ \t]*(={1,6})[ \t]*(.+?)[ \t]*=*[ \t]*\z/.match(line))
          emit(:HEADING, match[2], line_number, match.begin(2) + 1)
          return
        end

        # Round / section marker
        if (match = /\A[ \t]*-{2,}[ \t]*(.+?)[ \t]*-{0,}[ \t]*\z/.match(line))
          emit(:ROUND, match[1], line_number, match.begin(1) + 1)
          return
        end

        scanner = StringScanner.new(line)

        lex_date_and_time(scanner, line_number)

        scanner.skip(/[ \t]*/)

        return if scanner.eos?

        lex_match(scanner, line_number)
      end

      def lex_date_and_time(scanner, line_number)
        scanner.skip(/[ \t]*/)

        if scanner.scan(DATE_RE)
          value = scanner.matched
          emit(:DATE, value, line_number, scanner.pos - value.length + 1)

          scanner.skip(/[ \t]*/)

          if scanner.scan(TIME_RE)
            value = scanner.matched
            emit(:TIME, value, line_number, scanner.pos - value.length + 1)
          end

          return
        end

        if scanner.scan(TIME_RE)
          value = scanner.matched
          emit(:TIME, value, line_number, scanner.pos - value.length + 1)
        end
      end

      def lex_match(scanner, line_number)
        # Find the " v " separator. The text before it is the home team.
        before_separator = scanner.scan_until(/[ \t]+v[ \t]+/i)

        unless before_separator
          error("Expected team separator 'v'", line_number, scanner.pos + 1)
          return
        end

        separator = /[ \t]+v[ \t]+/i.match(before_separator)
        home = before_separator[0...separator.begin(0)].strip

        if home.empty?
          error("Missing home team", line_number, 1)
          return
        end

        home_col = line.index(home).to_i + 1
        emit(:HOME, home, line_number, home_col)

        # The scanner is now positioned at the away team.
        lex_away_team_and_score(scanner, line_number)
      end

      def lex_away_team_and_score(scanner, line_number)
        # Find a score, requiring whitespace before it.
        # This leaves the away team name intact.
        consumed = scanner.scan_until(
          /[ \t]+(?=#{SCORE_RE})/
        )

        unless consumed
          away = scanner.rest.strip

          if away.empty?
            error("Missing away team", line_number, scanner.pos + 1)
          else
            error("Missing score", line_number, scanner.pos + 1)
          end

          return
        end

        away = consumed.strip

        if away.empty?
          error("Missing away team", line_number, 1)
          return
        end

        away_col = scanner.pos - consumed.length + 1
        emit(:AWAY, away, line_number, away_col)

        scanner.skip(/[ \t]*/)

        score_col = scanner.pos + 1
        score = parse_score(scanner)

        unless score
          error("Invalid or missing score", line_number, score_col)
          return
        end

        emit(:SCORE, score, line_number, score_col)

        lex_attributes(scanner, line_number)
      end

      def parse_score(scanner)
        raw = scanner.scan(SCORE_RE)
        return nil unless raw

        pairs = raw.scan(/\d{1,2}\s*[-:]\s*\d{1,2}/)
                   .map { |pair| pair.gsub(/[ \t]/, "").tr(":", "-") }

        return nil if pairs.empty?

        score = Score.new(
          score: pairs.last,
          ht: pairs.length == 2 ? pairs.first : nil,
          ft: pairs.length == 2 ? pairs.last : nil,
          aet: false,
          pen: nil
        )

        # A following "aet" marks the match as having gone to extra time.
        scanner.skip(/[ \t]*/)
        if scanner.scan(/(?:aet|a\.e\.t\.|after extra time)\b/i)
          score.aet = true
        end

        # Penalty score, e.g. "(4-3 pen)" or "4-3 pen".
        scanner.skip(/[ \t]*/)
        if scanner.scan(/\(\s*(\d{1,2}\s*[-:]\s*\d{1,2})\s*(?:pen|pens|penalties)\s*\)/i)
          score.pen = Regexp.last_match(1).gsub(/[ \t]/, "").tr(":", "-")
        elsif scanner.scan(/(\d{1,2}\s*[-:]\s*\d{1,2})\s*(?:pen|pens|penalties)\b/i)
          score.pen = Regexp.last_match(1).gsub(/[ \t]/, "").tr(":", "-")
        end

        score
      end

      # Parse all remaining attributes without assuming their order.
      #
      # Supported:
      #   [FT] @ Vienna, Austria
      #   @ Vienna, Austria [FT]
      #   [FT] [AET] @ Vienna, Austria
      #   @ Vienna, Austria [FT] [AET]
      #
      def lex_attributes(scanner, line_number)
        seen_statuses = []
        seen_geo = false

        until scanner.eos?
          scanner.skip(/[ \t,;]*/)
          break if scanner.eos?

          attribute_col = scanner.pos + 1

          if scanner.scan(STATUS_RE)
            status = scanner[1].strip

            if status.empty?
              error("Empty status attribute", line_number, attribute_col)
              next
            end

            if seen_statuses.include?(status.downcase)
              warning("Repeated status: #{status}", line_number, attribute_col)
            end

            seen_statuses << status.downcase
            emit(:STATUS, status, line_number, attribute_col)
            next
          end

          if scanner.scan(/@/)
            if seen_geo
              warning("Repeated geography / venue attribute", line_number, attribute_col)
            end

            seen_geo = true

            geo_start = scanner.pos

            # Geography continues up to the next bracketed status,
            # regardless of whether that status appears before or after it.
            scanner.scan_until(/(?=[ \t]*\[)/) || scanner.terminate

            geo = scanner.string[geo_start...scanner.pos].strip

            if geo.empty?
              error("Empty geography / venue attribute", line_number, attribute_col)
              next
            end

            parts = geo.split(",").map(&:strip).reject(&:empty?)

            if parts.empty?
              error("Invalid geography / venue attribute", line_number, attribute_col)
              next
            end

            emit(:GEO, parts, line_number, attribute_col)
            next
          end

          unexpected = scanner.getch
          error(
            "Unexpected text after score: #{unexpected.inspect}",
            line_number,
            attribute_col
          )
        end
      end
    end
  end
end