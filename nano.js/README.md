
#  Football.TXT Nano in JavaScript


q: hello. can read the football.txt nano edition, readme & spec  - see @openfootball/spec/docs/nano  -
  and reference code (in ruby) - see @openfootball/spec/nano  -
  and generate a version in javascript?




a:
This is a dependency-free JavaScript implementation of the nano lexer and
parser. It uses Node.js built-ins only.

```js
const { parse } = require('./index');

const parser = parse('= Premier League\n2026-08-15\nArsenal v Chelsea 2-1\n');
console.log(parser.title);
console.log(parser.matches);
console.log(parser.errors);
console.log(JSON.stringify(parser.toJSON(), null, 2));
```



`parse(text)` returns a `Parser`. Callers can inspect `title`, `matches`, and
`errors`. Match dates are ISO date strings (or `null`), score values use a
`result` array or `ft`, `ht`, `et`, and `p` arrays, and `toJSON()` produces the
same compact shape as the Ruby reference exporter.

`new Lexer(text).tokenize()` returns tokens with `type`, `value`, `line`, and
one-based `col` fields.

Run the tests from this directory:

```sh
node --test
```





To try the lexer in a browser, open [`lexer.html`](lexer.html), paste a sample
into the text area, and choose **Tokenize**. It runs locally in the page and
does not upload the input. The browser API is available as
`window.NanoFootballTXT.Lexer` and `window.NanoFootballTXT.Token`.
