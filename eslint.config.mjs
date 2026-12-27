import js from '@eslint/js';
import tseslint from 'typescript-eslint';
import kit from './scripts/check-kit-rules.mjs';

const fast = globalThis.process.env.LINT_FAST === '1';

export default tseslint.config(
  { ignores: ['node_modules/', 'dist/', 'backend/', 'frontend/src/api/schema.d.ts'] },
  js.configs.recommended,
  ...(fast ? tseslint.configs.strict : tseslint.configs.strictTypeChecked),
  {
    files: ['**/*.{ts,tsx}'],
    languageOptions: fast ? {} : { parserOptions: { projectService: true } },
  },
  { files: ['**/*.{js,mjs,cjs}'], ...tseslint.configs.disableTypeChecked },
  {
    files: ['**/*.cjs'],
    languageOptions: {
      sourceType: 'commonjs',
      globals: { module: 'writable', require: 'readonly' },
    },
  },
  {
    files: ['frontend/src/**/*.{ts,tsx}'],
    plugins: { kit },
    rules: {
      'kit/no-else': 'error',
      'kit/no-nested-control': 'error',
      'kit/complex-private': 'error',
      'no-nested-ternary': 'error',
    },
  },
);
