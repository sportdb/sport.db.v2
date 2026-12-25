
import { Lexer } from './lexer.js';


const lexer = new Lexer('= Premier League\n2026-08-15\nArsenal v Chelsea 2-1\nAug 16\nLiverpool v Everton\n');
lexer.tokenize();

console.log(lexer.tokens);
console.log(lexer.errors);


console.log("bye");