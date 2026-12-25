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



const MONTHS = [
  ['January', 'Jan'],
  ['February', 'Feb'],
  ['March', 'Mar'],
  ['April', 'Apr'],
  ['May'],
  ['June', 'Jun'],
  ['July', 'Jul'],
  ['August', 'Aug'],
  ['September', 'Sept', 'Sep'],
  ['October', 'Oct'],
  ['November', 'Nov'],
  ['December', 'Dec'],
];

const DAYS = [
  ['Monday', 'Mon', 'Mo'],
  ['Tuesday', 'Tues', 'Tue', 'Tu'],
  ['Wednesday', 'Wed', 'We'],
  ['Thursday', 'Thurs', 'Thur', 'Thu', 'Th'],
  ['Friday', 'Fri', 'Fr'],
  ['Saturday', 'Sat', 'Sa'],
  ['Sunday', 'Sun', 'Su'],
];


function namesPattern(groups) {
  return groups.flat().sort((a, b) => b.length - a.length)
    .map((name) => name.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('|');
}

const MONTH_PATTERN = namesPattern(MONTHS);
const DAY_PATTERN   = namesPattern(DAYS);

const MONTH_MAP = new Map(MONTHS.flatMap((names, index) =>
  names.map((name) => [name.toLowerCase(), index + 1])));
const DAY_MAP = new Map(DAYS.flatMap((names, index) =>
  names.map((name) => [name.toLowerCase(), index + 1])));

const DATE_PATTERNS = [
  rx('iu')`^
            (?:
               (?<dayName> ${DAY_PATTERN}) ,? [ ]+
             )?
            (?<monthName> ${MONTH_PATTERN}) [ ]+
            (?<day> \\d{1,2})
            (?:
                 ,? [ ]+ (?<year> \\d{4})
            )?
            (?=[ ]|$)`,
  rx('iu')`^
              (?:
                 (?<dayName> ${DAY_PATTERN}) ,? [ ]+
              )?
              (?<day> \\d{1,2}) [ ]+
              (?<monthName> ${MONTH_PATTERN})
               (?:  [ ]+ (?<year> \\d{4})
               )?
              (?=[ ]|$)`,
  rx('u')`^
              (?<year> \\d{4}) -
              (?<month> \\d{1,2}) -
              (?<day> \\d{1,2})
            (?=[ ]|$)`,
];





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

export function findDate(source) {
  for (const pattern of DATE_PATTERNS) {
    const match = pattern.exec(source);
    if (match) return { text: match[0], value: dateValue(match) };
  }
  return null;
}
