import { defineConfig } from 'vite';
import { extensions, classicEmberSupport, ember } from '@embroider/vite';
import { babel } from '@rollup/plugin-babel';

export default defineConfig(({ command, mode }) => ({
  base:
    command === 'build' && mode === 'production'
      ? process.env.EMBER_BASE_URL || '/ProyectofinalDermakor/'
      : '/',
  build: {
    sourcemap: 'hidden',
  },
  plugins: [
    classicEmberSupport(),
    ember(),
    babel({
      babelHelpers: 'runtime',
      extensions,
    }),
  ],
}));
