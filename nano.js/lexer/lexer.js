'use strict';


// todos:
// - [ ] change to findDate to matchDate - why? why not?
// - [ ] break out more regex
// - [ ] use "univeral" rx (free-style) helper


import { findDate } from './token-date.js';
import { matchFullScore, matchSimpleScore } from './token-score.js';



const WORD = String.raw`(?:(?!--)[\p{L}0-9.'&/-])+`;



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


export { Lexer, Token };
