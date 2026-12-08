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
            PBKDF2_ITERATIONS: '1000',
            ACCESS_TOKEN_TTL_SECONDS: '900',
            REFRESH_TOKEN_TTL_SECONDS: '2592000',
            CORS_ORIGINS: '*',
          },
        },
      }),
    ],
    test: {
      setupFiles: ['./test/apply-migrations.ts'],
    },
  };
});
