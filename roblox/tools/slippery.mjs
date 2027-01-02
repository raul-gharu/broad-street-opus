/**
 * In JavaScript an empty string and the number 0 count as "no". In Roblox's language they count as "yes".
 * This finds every place in the collected code where that difference could matter.
 */
import { createRequire } from 'node:module';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ts = createRequire(import.meta.url)('typescript');
const here = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const F = ts.TypeFlags;

/** Could this be 0, '' or not-a-number? */
function slippery(t) {
  if (t.isUnion()) return t.types.some(slippery);
  if (t.flags & F.StringLiteral) return t.value === '';
  if (t.flags & F.NumberLiteral) return t.value === 0;
  return !!(t.flags & (F.NumberLike | F.StringLike | F.Any | F.Unknown));
}
const parts = (t) => (t.isUnion() ? t.types : [t]);

/** Every slippery test in the collected code: where it is, and how to ask the same question plainly. */
export function places() {
  const config = ts.parseJsonConfigFileContent(ts.readConfigFile(resolve(here, 'tsconfig.json'), ts.sys.readFile).config, ts.sys, here);
  const program = ts.createProgram(config.fileNames, { ...config.options, noEmit: true });
  const types = program.getTypeChecker();
  const found = [];
  const ask = (e) => {
    const all = parts(types.getTypeAtLocation(e));
    const none = all.some((t) => t.flags & (F.Undefined | F.Null));
    const words = all.every((t) => t.flags & (F.StringLike | F.Undefined | F.Null));
    const sums = all.every((t) => t.flags & (F.NumberLike | F.Undefined | F.Null));
    if (!words && !sums) return null;
    const zero = words ? "''" : '0';
    return none ? `${e.getText()} != null && ${e.getText()} !== ${zero}` : `(${e.getText()}) !== ${zero}`;
  };
  const check = (e, why, whole) => {
    while (ts.isParenthesizedExpression(e)) e = e.expression;
    const K = ts.SyntaxKind;
    if (ts.isBinaryExpression(e) && [K.AmpersandAmpersandToken, K.BarBarToken].includes(e.operatorToken.kind)) return; // its own sides are looked at separately
    if (!slippery(types.getTypeAtLocation(e))) return;
    const file = e.getSourceFile();
    const test = ask(e);
    const at = whole ?? e;
    const text = test && (whole ? `(${test} ? ${e.getText()} : ${whole.right.getText()})` : `(${test})`);
    found.push({ file: file.fileName, line: file.getLineAndCharacterOfPosition(e.getStart()).line + 1, why, what: e.getText().slice(0, 80), from: at.getStart(), to: at.getEnd(), text });
  };
  const walk = (n) => {
    const K = ts.SyntaxKind;
    if (ts.isIfStatement(n) || ts.isWhileStatement(n) || ts.isDoStatement(n)) check(n.expression, 'if/while');
    else if (ts.isForStatement(n) && n.condition) check(n.condition, 'for');
    else if (ts.isConditionalExpression(n)) check(n.condition, '?:');
    else if (ts.isPrefixUnaryExpression(n) && n.operator === K.ExclamationToken) check(n.operand, '!');
    else if (ts.isBinaryExpression(n) && n.operatorToken.kind === K.AmpersandAmpersandToken) {
      check(n.left, '&&');
      check(n.right, '&&');
    } else if (ts.isBinaryExpression(n) && n.operatorToken.kind === K.BarBarToken) check(n.left, '||', n);
    ts.forEachChild(n, walk);
  };
  const files = program.getSourceFiles().filter((f) => !f.isDeclarationFile && !f.fileName.includes('node_modules'));
  for (const f of files) walk(f);
  return { files: files.length, found };
}
