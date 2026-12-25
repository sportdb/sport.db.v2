q:  any ideas on how to best offer samples with tests  - ideally for any (programming) language?

a:

I’d make the **spec’s conformance corpus language-neutral**, then let each language have a small adapter that runs the same cases against its lexer and parser. That gives you shared behavior tests without requiring every implementation to share a framework or internal data model.

Use ordinary UTF-8 JSON files with one small case per record, grouped into lexer, parser, and error/recovery cases. Each case should have a stable ID, input text, and exact expected output. For example:

```json
{
  "id": "lexer.score.et-ht-pens",
  "input": "Arsenal v Chelsea 2-2 aet (1-1, 0-0), 5-4 pens\n",
  "expected": {
    "tokens": [
      { "type": "TEAM", "value": "Arsenal", "line": 1, "col": 1 },
      { "type": "VS", "line": 1, "col": 9 }
    ],
    "diagnostics": []
  }
}
```

The example is intentionally abbreviated; the actual expected token list should be complete. Keep expectations **public and normalized**: JSON values, one-based source positions, and stable diagnostic codes. Don’t expose Ruby structs, JavaScript classes, or other implementation-specific details.

I’d include focused cases for each rule—especially year rollover, weekday mismatches, time without date, comment handling, inheritance resets, malformed-line recovery, and scores—plus a few complete real-world samples for end-to-end checks. For invalid input, specify both the diagnostic and what happens to subsequent lines. Keep extensions and proposed features in separate test groups so implementations can report which profile they support.

Then each language’s test runner loads the corpus and compares its output to the expected JSON. That keeps the fixtures portable while allowing idiomatic runners in Ruby, JavaScript, and other languages. One important prerequisite: settle the spec’s remaining ambiguous rules and diagnostic shape before treating expected outputs as normative.



---

```
[
  {
    "type": "H1",
    "value": "Mauritius Republic Cup 2015",
    "line": 1,
    "col": 1
  },
  {
    "type": "BLANK",
    "line": 2,
    "col": 1
  },
  {
    "type": "ROUND_HEADER",
    "value": [
      "Round 1"
    ],
    "line": 3,
    "col": 1
  },
  {
    "type": "DATE_HEADER",
    "value": {
      "y": 2015,
      "m": 1,
      "d": 24
    },
    "line": 4,
    "col": 1
  },
  {
    "type": "TEAM",
    "value": "Savanne SC",
    "line": 5,
    "col": 3
  },
  {
    "type": "VS",
    "line": 5,
    "col": 32
  },
  {
    "type": "TEAM",
    "value": "La Cure Waves",
    "line": 5,
    "col": 36
  },
  {
    "type": "SCORE",
    "value": [
      1,
      4
    ],
    "line": 5,
    "col": 60
  },
  {
    "type": "END",
    "line": 5,
    "col": 63
  },

  ...


  {
    "type": "TEAM",
    "value": "GRSE Wanderers",
    "line": 12,
    "col": 3
  },
  {
    "type": "VS",
    "line": 12,
    "col": 32
  },
  {
    "type": "TEAM",
    "value": "Plaisance Sputnik",
    "line": 12,
    "col": 34
  },
  {
    "type": "SCORE_FULL",
    "value": {
      "ft": [
        1,
        1
      ],
      "p": [
        5,
        3
      ]
    },
    "line": 12,
    "col": 58
  },
  {
    "type": "END",
    "line": 12,
    "col": 67
  }
```