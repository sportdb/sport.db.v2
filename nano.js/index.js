'use strict';

const MONTHS = [
  ['January', 'Jan'], ['February', 'Feb'], ['March', 'Mar'],
  ['April', 'Apr'], ['May'], ['June', 'Jun'], ['July', 'Jul'],
  ['August', 'Aug'], ['September', 'Sept', 'Sep'], ['October', 'Oct'],
  ['November', 'Nov'], ['December', 'Dec'],
];
const DAYS = [
  ['Monday', 'Mon', 'Mo'], ['Tuesday', 'Tues', 'Tue', 'Tu'],
  ['Wednesday', 'Wed', 'We'], ['Thursday', 'Thurs', 'Thur', 'Thu', 'Th'],
  ['Friday', 'Fri', 'Fr'], ['Saturday', 'Sat', 'Sa'], ['Sunday', 'Sun', 'Su'],
];

function namesPattern(groups) {
  return groups.flat().sort((a, b) => b.length - a.length)
    .map((name) => name.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('|');
}

const MONTH_PATTERN = namesPattern(MONTHS);
const DAY_PATTERN = namesPattern(DAYS);
const MONTH_MAP = new Map(MONTHS.flatMap((names, index) =>
  names.map((name) => [name.toLowerCase(), index + 1])));
const DAY_MAP = new Map(DAYS.flatMap((names, index) =>
  names.map((name) => [name.toLowerCase(), index + 1])));

const DATE_PATTERNS = [
  new RegExp(`^(?:(?<dayName>${DAY_PATTERN}),? +)?(?<monthName>${MONTH_PATTERN}) +(?<day>\\d{1,2})(?:,? +(?<year>\\d{4}))?(?= |$)`, 'iu'),
  new RegExp(`^(?:(?<dayName>${DAY_PATTERN}),? +)?(?<day>\\d{1,2}) +(?<monthName>${MONTH_PATTERN})(?: +(?<year>\\d{4}))?(?= |$)`, 'iu'),
  /^(?<year>\d{4})-(?<month>\d{1,2})-(?<day>\d{1,2})(?= |$)/u,
];

const WORD = String.raw`(?:(?!--)[\p{L}0-9.'&/-])+`;
const SCORE_PAIR = String.raw`\d{1,2}-\d{1,2}`;
const PEN = String.raw`(?:pens|pen\.?|p\.?)(?![\p{L}\p{N}_])`;
const AET = String.raw`(?:aet|a\.e\.t\.?)(?![\p{L}\p{N}_])`;

function dateValue(match) {
  const groups = match.groups;
  const value = {};
  if (groups.year) value.y = Number(groups.year);
  if (groups.month) value.m = Number(groups.month);
  if (groups.monthName) value.m = MONTH_MAP.get(groups.monthName.toLowerCase());
  if (groups.day) value.d = Number(groups.day);
  if (groups.dayName) value.wday = DAY_MAP.get(groups.dayName.toLowerCase());
  return value;
}

function findDate(source) {
  for (const pattern of DATE_PATTERNS) {
    const match = pattern.exec(source);
    if (match) return { text: match[0], value: dateValue(match) };
  }
  return null;
}

function matchFullScore(source) {
  const et = new RegExp(`^(${SCORE_PAIR}) *${AET}(?: *\\( *(?<ft>${SCORE_PAIR})(?: *, *(?<ht>${SCORE_PAIR}))? *\\))?(?: *, *(?<pen>${SCORE_PAIR}) *${PEN})?(?= |$)`, 'iu');
  let match = et.exec(source);
  if (match) {
    const score = { et: match[1].split('-').map(Number) };
    if (match.groups.ft) score.ft = match.groups.ft.split('-').map(Number);
    if (match.groups.ht) score.ht = match.groups.ht.split('-').map(Number);
    if (match.groups.pen) score.p = match.groups.pen.split('-').map(Number);
    return { text: match[0], value: score };
  }

  const ft = new RegExp(`^(?<ft>${SCORE_PAIR})(?: *\\( *(?<ht>${SCORE_PAIR}) *\\)(?: *, *(?<pen>${SCORE_PAIR}) *${PEN})?| *, *(?<penOnly>${SCORE_PAIR}) *${PEN})(?= |$)`, 'iu');
  match = ft.exec(source);
  if (match) {
    const score = { ft: match.groups.ft.split('-').map(Number) };
    if (match.groups.ht) score.ht = match.groups.ht.split('-').map(Number);
    const penalty = match.groups.pen || match.groups.penOnly;
    if (penalty) score.p = penalty.split('-').map(Number);
    return { text: match[0], value: score };
  }

  const penaltyOnly = new RegExp(`^(${SCORE_PAIR}) *${PEN}(?= |$)`, 'iu');
  match = penaltyOnly.exec(source);
  if (match) return { text: match[0], value: { p: match[1].split('-').map(Number) } };
  return null;
}

function matchSimpleScore(source) {
  const match = new RegExp(`^(${SCORE_PAIR})(?= |$)`, 'u').exec(source);
  return match ? { text: match[0], value: match[1].split('-').map(Number) } : null;
}

class Token {
  constructor(type, value, line, col) {
    this.type = type;
    this.value = value;
    this.line = line;
    this.col = col;
  }
}

class Lexer {
  constructor(text) {
    this.text = text;
    this.tokens = [];
    this.errors = [];
  }

  tokenize() {
    this.tokens = [];
    this.errors = [];
    const lines = this.text.split(/\n/);
    if (this.text.endsWith('\n')) lines.pop();

    lines.forEach((original, index) => {
      const lineNumber = index + 1;
      let line = original.replace(/\r$/, '').replace(/\s+$/u, '');
      const emit = (type, value, col) =>
        new Token(type, value, lineNumber, col || 1);
      if (/^ *#/.test(line)) return;
      line = line.replace(/ *#.*$/u, '');
      const first = line.trimStart()[0];

      try {
        let tokens;
        if (line.length === 0) {
          tokens = [emit('BLANK')];
        } else if (first === '=') {
          const heading = /^ *(?<marker>={1,6}) *(?<text>[^= ].*?) *[=]* *$/u.exec(line);
          if (!heading) throw this.lineError(`broken heading '${line.slice(line.indexOf('='))}'`, lineNumber, line.indexOf('=') + 1);
          tokens = [emit(`H${heading.groups.marker.length}`, heading.groups.text, heading.index + 1)];
        } else {
          const round = this.parseRound(line);
          const dateIndent = line.match(/^ */u)[0].length;
          const date = findDate(line.slice(dateIndent));
          if (round) {
            tokens = [emit('ROUND_HEADER', round.value, round.col)];
          } else if (date && line.slice(dateIndent + date.text.length).trim() === '') {
            tokens = [emit('DATE_HEADER', date.value, dateIndent + 1)];
          } else {
            tokens = this.parseMatchLine(line, lineNumber, emit);
          }
        }
        this.tokens.push(...tokens);
      } catch (error) {
        if (!error.lineError) throw error;
        this.errors.push({ msg: error.message, line: error.line, col: error.col });
        this.tokens.push(new Token('ERROR', line, error.line, error.col));
      }
    });
    return this.tokens;
  }

  lineError(message, line, col) {
    const error = new Error(message);
    error.lineError = true;
    error.line = line;
    error.col = col;
    return error;
  }

  parseRound(line) {
    let match = /^ *([▪─]) *(.+?) *(?:\1+ *)?$/u.exec(line);
    if (match) return { value: match[2].split(',').map((part) => part.trim()), col: match.index + 1 };
    match = /^ *(-{2}) *(.+?) *(?:-{2,} *)?$/u.exec(line);
    if (match) return { value: match[2].split(',').map((part) => part.trim()), col: match.index + 1 };
    match = /^ *(::) *(.+?) *(?::{2,} *)?$/u.exec(line);
    if (match) return { value: match[2].split(',').map((part) => part.trim()), col: match.index + 1 };
    return null;
  }

  parseMatchLine(line, lineNumber, emit) {
    const pending = [];
    let pos = 0;
    const skipSpaces = () => {
      const match = / +/y;
      match.lastIndex = pos;
      const result = match.exec(line);
      if (result) pos = match.lastIndex;
    };
    const fail = (message) => { throw this.lineError(message, lineNumber, pos + 1); };
    const scanDate = () => {
      const date = findDate(line.slice(pos));
      if (!date) return false;
      pending.push(emit('DATE', date.value, pos + 1));
      pos += date.text.length;
      skipSpaces();
      return true;
    };

    skipSpaces();
    scanDate();
    const timeMatch = /^(\d{1,2}):(\d{2})(?= |$)/u.exec(line.slice(pos));
    if (timeMatch) {
      const hour = Number(timeMatch[1]);
      const minute = Number(timeMatch[2]);
      if (hour > 23 || minute > 59) fail(`time '${timeMatch[0]}' out-of-range`);
      pending.push(emit('TIME', { h: hour, m: minute }, pos + 1));
      pos += timeMatch[0].length;
      skipSpaces();
    }

    const team = (home) => {
      const delimiter = home ? '(?:vs\\.?|v|-) +|\\d+-\\d+' : '- +|\\d+-\\d+';
      const pattern = new RegExp(`^${WORD}(?: +(?!${delimiter})${WORD})*(?= +|$)`, 'u');
      const match = pattern.exec(line.slice(pos));
      if (!match || !/\p{L}/u.test(match[0])) fail(`expected <${home ? 'home' : 'away'} team> in match line`);
      pending.push(emit('TEAM', match[0], pos + 1));
      pos += match[0].length;
      skipSpaces();
    };

    team(true);
    const vs = /^(?:vs\.?|v|-)(?= +)/iu.exec(line.slice(pos));
    if (!vs) fail("expected 'v' in match line");
    pending.push(emit('VS', undefined, pos + 1));
    pos += vs[0].length;
    skipSpaces();
    team(false);

    let score = matchFullScore(line.slice(pos));
    if (score) {
      pending.push(emit('SCORE_FULL', score.value, pos + 1));
      pos += score.text.length;
      skipSpaces();
    } else {
      score = matchSimpleScore(line.slice(pos));
      if (score) {
        pending.push(emit('SCORE', score.value, pos + 1));
        pos += score.text.length;
        skipSpaces();
      }
    }

    const geoPattern = new RegExp(`^@ +(?<text>${WORD}(?: +${WORD})*(?: *, *${WORD}(?: +${WORD})*)*)(?= +|$)`, 'u');
    const geo = geoPattern.exec(line.slice(pos));
    if (geo) {
      pending.push(emit('GEO', geo.groups.text.split(',').map((part) => part.trim()), pos + 1));
      pos += geo[0].length;
      skipSpaces();
    }

    const status = /^\[(?<text>[^\]]*)\]/u.exec(line.slice(pos));
    if (status) {
      pending.push(emit('STATUS', status.groups.text, pos + 1));
      pos += status[0].length;
      skipSpaces();
    }
    if (pos !== line.length) fail(`unexpected rest ${JSON.stringify(line.slice(pos))} in match line`);
    pending.push(emit('END', undefined, pos + 1));
    return pending;
  }
}

function isoDate(year, month, day) {
  const date = new Date(Date.UTC(year, month - 1, day));
  if (date.getUTCFullYear() !== year || date.getUTCMonth() !== month - 1 || date.getUTCDate() !== day) return null;
  return `${String(year).padStart(4, '0')}-${String(month).padStart(2, '0')}-${String(day).padStart(2, '0')}`;
}

class Parser {
  constructor(text) {
    this.lexer = new Lexer(text);
    this.tokens = this.lexer.tokenize();
    this.errors = [...this.lexer.errors];
    this.matches = [];
    this.title = null;
    this.sects = [];
    this.round = null;
    this.date = null;
    this.time = null;
    this.lastYear = null;
  }

  consume() { return this.tokens.shift(); }
  take(...types) {
    return this.tokens[0] && types.includes(this.tokens[0].type) ? this.consume() : null;
  }

  parse() {
    while (this.tokens.length) {
      const type = this.tokens[0].type;
      if (type === 'ERROR') {
        this.consume();
        this.date = null;
        this.time = null;
      } else if (type === 'H1') {
        const token = this.consume();
        if (this.title) this.error('duplicate h1/title', token);
        else this.title = token.value;
        this.round = this.date = this.time = null;
      } else if (/^H[2-6]$/.test(type)) {
        const token = this.consume();
        const level = Number(type.slice(1));
        this.sects = this.sects.slice(0, level - 2);
        this.sects[level - 2] = token.value;
        this.round = this.date = this.time = null;
      } else if (type === 'BLANK') {
        this.consume();
        this.date = this.time = null;
      } else if (type === 'ROUND_HEADER') {
        this.round = this.consume().value;
        this.date = this.time = null;
      } else if (type === 'DATE_HEADER') {
        this.date = this.buildDate(this.consume());
        this.time = null;
      } else {
        this.parseMatch();
      }
    }
    return this.matches;
  }

  parseMatch() {
    const dateToken = this.take('DATE');
    const timeToken = this.take('TIME');
    const home = this.take('TEAM');
    const vs = this.take('VS');
    const away = this.take('TEAM');
    if (!home || !vs || !away) {
      this.error('malformed match line - expected TEAM VS TEAM', this.tokens[0] || home || vs || away);
      this.discardThroughEnd();
      return;
    }
    const score = this.take('SCORE', 'SCORE_FULL');
    const geo = this.take('GEO');
    const status = this.take('STATUS');
    if (!this.tokens[0] || this.tokens[0].type !== 'END') {
      this.error(`unexpected ${this.tokens[0] ? this.tokens[0].type : 'end of input'} in match line`, this.tokens[0] || away);
      this.discardThroughEnd();
      return;
    }
    this.consume();

    let date = this.date;
    if (dateToken) {
      date = this.buildDate(dateToken);
      if (!date) return;
      this.date = date;
      this.time = null;
    }
    let time = this.time;
    if (timeToken) {
      time = `${String(timeToken.value.h).padStart(2, '0')}:${String(timeToken.value.m).padStart(2, '0')}`;
      this.time = time;
    }
    const normalizedScore = score
      ? Array.isArray(score.value) ? { result: score.value } : score.value
      : null;
    this.matches.push({
      sects: this.sects.slice(),
      round: this.round ? this.round.slice() : null,
      date,
      time,
      team1: home.value,
      team2: away.value,
      score: normalizedScore,
      geo: geo ? geo.value : null,
      status: status ? status.value : null,
    });
  }

  discardThroughEnd() {
    while (this.tokens.length && this.tokens[0].type !== 'END') this.consume();
    if (this.tokens[0]) this.consume();
  }

  buildDate(token) {
    const { y, m, d } = token.value;
    let year = y;
    if (year == null) {
      if (this.lastYear == null) {
        this.error('year expected for (first) date; cannot infer or guess', token);
        return null;
      }
      year = this.lastYear;
    } else {
      this.lastYear = year;
    }
    const date = isoDate(year, m, d);
    if (!date) {
      this.error(`invalid date ${String(year).padStart(4, '0')}-${String(m).padStart(2, '0')}-${String(d).padStart(2, '0')}`, token);
      return null;
    }
    return date;
  }

  error(msg, token) {
    this.errors.push({ msg, line: token ? token.line : 1, col: token ? token.col : 1 });
  }

  toJSON() {
    return {
      title: this.title,
      matches: this.matches.map((match) => {
        const result = {};
        if (match.round) result.round = match.round.join(', ');
        if (match.date) {
          result.date = match.date;
          if (match.time) result.time = match.time;
        }
        result.team1 = match.team1;
        result.team2 = match.team2;
        if (match.score) {
          result.score = match.score.result || Object.fromEntries(
            Object.entries(match.score).filter(([key]) => key !== 'result'));
        }
        if (match.status) result.status = match.status;
        if (match.geo) result.ground = match.geo.join(', ');
        return result;
      }),
    };
  }
}

function parse(text) {
  const parser = new Parser(text);
  parser.parse();
  return parser;
}

if (typeof module !== 'undefined' && module.exports) {
  module.exports = { Lexer, Parser, Token, parse };
}

if (typeof window !== 'undefined') {
  window.NanoFootballTXT = { Lexer, Token };
}
