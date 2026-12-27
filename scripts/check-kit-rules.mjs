const branchOrLoop = new Set([
  'IfStatement',
  'ForStatement',
  'ForInStatement',
  'ForOfStatement',
  'WhileStatement',
  'DoWhileStatement',
]);
const leaving = new Set([
  'ReturnStatement',
  'ContinueStatement',
  'BreakStatement',
  'ThrowStatement',
]);
const decisions = new Set([
  'IfStatement',
  'ConditionalExpression',
  'ForStatement',
  'ForInStatement',
  'ForOfStatement',
  'WhileStatement',
  'DoWhileStatement',
  'CatchClause',
  'LogicalExpression',
]);
const complexityLimit = 10;

const onlyStatement = (node) =>
  node.type === 'BlockStatement' && node.body.length === 1 ? node.body[0] : node;

const isGuard = (node) =>
  node.type === 'IfStatement' &&
  !node.alternate &&
  leaving.has(onlyStatement(node.consequent).type);

const enclosingControl = (node) => {
  const parent = node.parent;
  if (branchOrLoop.has(parent?.type)) return parent;
  if (parent?.type === 'BlockStatement' && branchOrLoop.has(parent.parent?.type))
    return parent.parent;
  return null;
};

const isDecision = (node) =>
  decisions.has(node.type) || (node.type === 'SwitchCase' && Boolean(node.test));

const childrenOf = (node) =>
  Object.entries(node)
    .filter(([key]) => key !== 'parent')
    .flatMap(([, value]) => (Array.isArray(value) ? value : [value]))
    .filter((value) => typeof value?.type === 'string');

const decisionsIn = (node) =>
  Number(isDecision(node)) + childrenOf(node).reduce((sum, child) => sum + decisionsIn(child), 0);

const complexityOf = (body) => 1 + decisionsIn(body);

const isFunction = (node) =>
  /^(FunctionExpression|ArrowFunctionExpression)$/.test(node?.type ?? '');

const isPrivateMethod = (member) =>
  member.type === 'MethodDefinition' &&
  (['private', 'protected'].includes(member.accessibility) ||
    member.key.type === 'PrivateIdentifier');

const hiddenFunctions = (program) => {
  const exported = new Set(
    program.body.flatMap((statement) =>
      statement.type === 'ExportNamedDeclaration' && !statement.source
        ? statement.specifiers.map((specifier) => specifier.local.name)
        : [],
    ),
  );
  const isHidden = (name) => !exported.has(name) && !/^[A-Z]/.test(name);
  return program.body.flatMap((statement) => {
    const declaration = statement.declaration ?? statement;
    const classMethods =
      declaration.type === 'ClassDeclaration'
        ? declaration.body.body
            .filter(isPrivateMethod)
            .map((member) => [member.key.name, member.value])
        : [];
    if (statement.type === 'FunctionDeclaration' && isHidden(statement.id.name))
      return [[statement.id.name, statement], ...classMethods];
    if (statement.type === 'VariableDeclaration')
      return statement.declarations
        .filter((declarator) => isFunction(declarator.init) && isHidden(declarator.id.name))
        .map((declarator) => [declarator.id.name, declarator.init]);
    return classMethods;
  });
};

export default {
  rules: {
    'no-else': {
      meta: { type: 'suggestion', schema: [] },
      create: (context) => ({
        'IfStatement[alternate]': (node) =>
          context.report({
            loc: context.sourceCode.getTokenBefore(node.alternate).loc,
            message: 'No else: return early, or use a lookup table or switch.',
          }),
      }),
    },
    'no-nested-control': {
      meta: { type: 'suggestion', schema: [] },
      create: (context) => {
        const check = (node) => {
          if (!enclosingControl(node) || isGuard(node)) return;
          context.report({
            node,
            message:
              'No if or loop inside another if or loop. Move the inner part into a named, tested function. A one-line guard (if … return/continue/break/throw) is fine.',
          });
        };
        return Object.fromEntries([...branchOrLoop].map((type) => [type, check]));
      },
    },
    'complex-private': {
      meta: { type: 'suggestion', schema: [] },
      create: (context) => ({
        'Program:exit': (program) =>
          hiddenFunctions(program)
            .map(([name, node]) => [name, node, complexityOf(node.body)])
            .filter(([, , complexity]) => complexity > complexityLimit)
            .forEach(([name, node, complexity]) =>
              context.report({
                node,
                message: `Hidden function ${name} has complexity ${complexity} (limit ${complexityLimit}). Make it a separate object with its own tests, and agree its responsibility with the user.`,
              }),
            ),
      }),
    },
  },
};
