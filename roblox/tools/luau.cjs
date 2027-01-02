/** What the converter gets wrong for Roblox's language: two things put right as it goes, and two it refuses to pass. */
const ts = require('typescript');
const lua = require('typescript-to-lua');
const K = ts.SyntaxKind;

const BITS = { [K.CaretToken]: 'bxor', [K.BarToken]: 'bor', [K.GreaterThanGreaterThanGreaterThanToken]: 'rshift' };
const NEVER = [K.AmpersandToken, K.LessThanLessThanToken, K.GreaterThanGreaterThanToken, K.CaretEqualsToken, K.BarEqualsToken, K.AmpersandEqualsToken];

/** Does this loop skip ahead with `continue`? Loops and functions inside it look after themselves. */
const skips = (n) => ts.isContinueStatement(n) || (!ts.isIterationStatement(n, false) && !ts.isFunctionLike(n) && !!ts.forEachChild(n, skips));

module.exports = {
  visitors: {
    // a counting loop that says `continue` would skip the counting too, and never end
    [K.ForStatement]: (node, context) => {
      if (skips(node.statement)) throw new Error(`continue inside a counting loop: ${node.getSourceFile().fileName} ${node.getText().slice(0, 90)}`);
      return context.superTransformStatements(node);
    },
    // `if a then b else c` swallows whatever follows it, so every one of them goes in brackets
    [K.ConditionalExpression]: (node, context) => lua.createParenthesizedExpression(context.superTransformExpression(node), node),
    // Roblox does its bit-twiddling with functions, not with symbols
    [K.BinaryExpression]: (node, context) => {
      const op = node.operatorToken.kind;
      if (NEVER.includes(op)) throw new Error(`no Roblox version of ${node.getText()}`);
      if (!BITS[op]) return context.superTransformExpression(node);
      const call = lua.createTableIndexExpression(lua.createIdentifier('bit32'), lua.createStringLiteral(BITS[op]));
      return lua.createCallExpression(call, [context.transformExpression(node.left), context.transformExpression(node.right)], node);
    },
  },
};
