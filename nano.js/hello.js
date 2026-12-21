const { parse } = require('./index');

const parser = parse('= Premier League\n2026-08-15\nArsenal v Chelsea 2-1\n');

console.log(parser.title);
console.log(parser.matches);
console.log(parser.errors);

console.log(JSON.stringify(parser.toJSON(), null, 2));
