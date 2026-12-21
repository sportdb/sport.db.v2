'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const { Lexer, parse } = require('./index');

function lex(text) {
  const lexer = new Lexer(text);
  return { tokens: lexer.tokenize(), errors: lexer.errors };
}

test('lexes basic and full score formats', () => {
  const cases = [
    ['2-1', 'SCORE', [2, 1]],
    ['2-1 (1-0)', 'SCORE_FULL', { ft: [2, 1], ht: [1, 0] }],
    ['2-2 aet (1-1, 0-0), 5-4 pen', 'SCORE_FULL', { et: [2, 2], ft: [1, 1], ht: [0, 0], p: [5, 4] }],
    ['1-1, 3-4 pen', 'SCORE_FULL', { ft: [1, 1], p: [3, 4] }],
    ['3-4p', 'SCORE_FULL', { p: [3, 4] }],
  ];
  for (const [notation, type, value] of cases) {
    const result = lex(`Arsenal v Chelsea ${notation}`);
    assert.deepEqual(result.errors, [], notation);
    assert.deepEqual(result.tokens.map(({ type: tokenType, value: tokenValue }) => [tokenType, tokenValue]),
      [['TEAM', 'Arsenal'], ['VS', undefined], ['TEAM', 'Chelsea'], [type, value], ['END', undefined]], notation);
  }
  assert.equal(lex('Arsenal v Chelsea 4-3 penny').errors.length, 1);
});

test('supports dates, Unicode teams, round, venue, status, and comments', () => {
  const result = lex([
    '= Champions League # title note',
    '▪ Quarter-finals, 1st Leg ▪',
    '2024-04-01',
    '  20:45 FC Barcelona v Atlético Madrid 1-1 @ Camp Nou, Barcelona [abandoned]',
  ].join('\n'));
  assert.deepEqual(result.errors, []);
  assert.deepEqual(result.tokens.map(({ type }) => type),
    ['H1', 'ROUND_HEADER', 'DATE_HEADER', 'TIME', 'TEAM', 'VS', 'TEAM', 'SCORE', 'GEO', 'STATUS', 'END']);
  assert.deepEqual(result.tokens[1].value, ['Quarter-finals', '1st Leg']);
  assert.deepEqual(result.tokens[8].value, ['Camp Nou', 'Barcelona']);
});

test('parses the sample with inherited date, time, and round', () => {
  const source = fs.readFileSync(path.join(__dirname, '../../samples-nano/test.txt'), 'utf8');
  const parser = parse(source);
  assert.equal(parser.title, null);
  assert.equal(parser.matches.length, 38);
  assert.deepEqual(parser.errors, []);
  const barcelona = parser.matches.find((match) => match.team1 === 'FC Barcelona');
  assert.equal(barcelona.date, '2024-04-01');
  assert.equal(barcelona.time, '20:45');
  assert.deepEqual(barcelona.sects, ['Champions League']);
  assert.deepEqual(barcelona.geo, ['Camp Nou', 'Barcelona']);
});

test('parses all fixtures in the documented Premier League sample', () => {
  const source = fs.readFileSync(path.join(__dirname, '../../samples-nano/premierleague.txt'), 'utf8');
  const parser = parse(source);
  assert.equal(parser.title, 'English Premier League 2026/27');
  assert.equal(parser.matches.length, 100);
  assert.deepEqual(parser.errors, []);
  const json = parser.toJSON();
  assert.equal(json.matches[0].date, '2026-08-21');
  assert.deepEqual(json.matches[0].score, { ft: [3, 0], ht: [2, 0] });
  assert.equal(json.matches[0].round, 'Matchday 1');
});

test('reports invalid calendar dates and out-of-range kickoff times', () => {
  const parser = parse('= League\n2026-02-30\n24:00 A v B\n');
  assert.equal(parser.matches.length, 0);
  assert.equal(parser.errors.length, 2);
  assert.ok(parser.errors.some(({ msg }) => /invalid date/.test(msg)));
  assert.ok(parser.errors.some(({ msg }) => /out-of-range/.test(msg)));
});
