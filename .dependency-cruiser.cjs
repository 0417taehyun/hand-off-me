/** Frontend import rules. Backend boundaries are checked by import-linter (backend/.importlinter). */
module.exports = {
  forbidden: [
    { name: 'no-circular', severity: 'error', from: {}, to: { circular: true } },
    {
      name: 'api-types-are-generated',
      comment: 'frontend/src/api holds generated files only; it must not import app code.',
      severity: 'error',
      from: { path: '^frontend/src/api' },
      to: { path: '^frontend/src/(?!api)' },
    },
  ],
  options: { tsConfig: { fileName: 'tsconfig.json' }, doNotFollow: { path: 'node_modules' } },
};
