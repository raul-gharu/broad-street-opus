/**
 * In JavaScript an empty string and the number 0 count as "no". In Roblox's language they count as "yes".
 * This reads the rules the two versions share and stops the build wherever that difference could matter.
 *   node roblox/tools/truthy.mjs
 */
import { createRequire } from 'node:module';
import { dirname, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ts = createRequire(import.meta.url)('typescript');
const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(here, '../..');
const config = ts.parseJsonConfigFileContent(ts.readConfigFile(resolve(here, '../tsconfig.json'), ts.sys.readFile).config, ts.sys, resolve(here, '..'));
const program = ts.createProgram(config.fileNames, { ...config.options, noEmit: true });
const types = program.getTypeChecker();
const F = ts.TypeFlags;
let bad = 0;

/** Could this be 0, '' or not-a-number? */
function slippery(t) {
  if (t.isUnion()) return t.types.some(slippery);
  if (t.flags & F.StringLiteral) return t.value === '';
  if (t.flags & F.NumberLiteral) return t.value === 0;
  return !!(t.flags & (F.NumberLike | F.StringLike | F.Any | F.Unknown));
}
function check(e, why) {
  while (ts.isParenthesizedExpression(e)) e = e.expression;
  if (ts.isBinaryExpression(e) && [ts.SyntaxKind.AmpersandAmpersandToken, ts.SyntaxKind.BarBarToken].includes(e.operatorToken.kind)) return; // its own sides are looked at separately
  if (!slippery(types.getTypeAtLocation(e))) return;
  const file = e.getSourceFile();
  const { line } = file.getLineAndCharacterOfPosition(e.getStart());
  console.log(`${relative(root, file.fileName)}:${line + 1}  ${why}  ${e.getText().slice(0, 80)}`);
  bad++;
}
function walk(n) {
  if (ts.isIfStatement(n) || ts.isWhileStatement(n) || ts.isDoStatement(n)) check(n.expression, 'if/while');
  else if (ts.isForStatement(n) && n.condition) check(n.condition, 'for');
  else if (ts.isConditionalExpression(n)) check(n.condition, '?:');
  else if (ts.isPrefixUnaryExpression(n) && n.operator === ts.SyntaxKind.ExclamationToken) check(n.operand, '!');
  else if (ts.isBinaryExpression(n) && n.operatorToken.kind === ts.SyntaxKind.AmpersandAmpersandToken) {
    check(n.left, '&&');
    check(n.right, '&&');
  } else if (ts.isBinaryExpression(n) && n.operatorToken.kind === ts.SyntaxKind.BarBarToken) check(n.left, '||');
  ts.forEachChild(n, walk);
}
const files = program.getSourceFiles().filter((f) => !f.isDeclarationFile && !f.fileName.includes('node_modules'));
for (const f of files) walk(f);
console.log(`${files.length} files read, ${bad} places where the two languages would disagree`);
process.exitCode = bad ? 1 : 0;
