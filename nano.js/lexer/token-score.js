'use strict';

const rx = (flags = '') => (strings, ...values) => {
  const raw = String.raw({ raw: strings }, ...values);

  const pattern = raw.replace(
    // 1. Escaped chars
    // 2. Character classes [...]
    // 3. Line comments
    // 4. Whitespace
    /\\.|\[(?:\\.|[^\]])*\]|#[^\n]*|\s+/g,
    (token) => {
      if (token.startsWith('\\')) return token; // keep \d, \s, \x20, etc.
      if (token.startsWith('['))  return token; // keep [ ], [ \t], etc.
      if (token.startsWith('#'))  return '';    // drop comments
      return '';                                // drop layout whitespace
    }
  );

  return new RegExp(pattern, flags);
};





const SCORE_PAIR = String.raw`\d{1,2}-\d{1,2}`;
const PEN = String.raw`(?:pens|pen\.?|p\.?)(?![\p{L}\p{N}_])`;
const AET = String.raw`(?:aet|a\.e\.t\.?)(?![\p{L}\p{N}_])`;



// const et = new RegExp(`^(${SCORE_PAIR}) *${AET}(?: *\\( *(?<ft>${SCORE_PAIR})(?: *, *(?<ht>${SCORE_PAIR}))? *\\))?(?: *, *(?<pen>${SCORE_PAIR}) *${PEN})?(?= |$)`, 'iu');
const SCORE_ET_RX = rx('iu')`^
                (${SCORE_PAIR}) [ ]* ${AET}
                (?: [ ]*
                     \\([ ]*(?<ft> ${SCORE_PAIR})
                      (?:
                          [ ]*, [ ]* (?<ht> ${SCORE_PAIR}))? [ ]* \\)
                      )?
                (?: [ ]*, [ ]* (?<pen> ${SCORE_PAIR}) [ ]* ${PEN}
                )?
                (?= [ ]|$)`;


export function matchFullScore(source) {
  let match = SCORE_ET_RX.exec(source);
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

export function matchSimpleScore(source) {
  const match = new RegExp(`^(${SCORE_PAIR})(?= |$)`, 'u').exec(source);
  return match ? { text: match[0], value: match[1].split('-').map(Number) } : null;
}
