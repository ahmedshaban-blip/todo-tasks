import { defineConfig } from 'vitest/config';
import { cloudflareTest, readD1Migrations } from '@cloudflare/vitest-plugin';

export default defineConfig(async () => {
  const migrations = await readD1Migrations('./migrations');

  return {
    plugins: [
      cloudflareTest({
        wrangler: { configPath: './wrangler.toml' },
        miniflare: {
          bindings: {
            TEST_MIGRATIONS: migrations,
            // Test-only values. Production reads its own from Worker secrets.
            AUTH_SECRET: 'test-only-secret-value-with-more-than-32-characters',
            PBKDF2_ITERATIONS: '2000',
            ACCESS_TOKEN_TTL_SECONDS: '900',
            REFRESH_TOKEN_TTL_SECONDS: '2592000',
            CORS_ORIGINS: '*',
            // Short block so a test can watch it lift; the delay is the real one.
            LOGIN_BLOCK_SECONDS: '1',
            LOGIN_WINDOW_SECONDS: '900',
            LOGIN_FAILURE_DELAY_MS: '300',
          },
        },
      }),
    ],
    test: {
      setupFiles: ['./test/apply-migrations.ts'],
      // Two tests wait out a sign-in block and several failed-attempt delays.
      testTimeout: 20_000,
    },
  };
});
