import { defineConfig } from 'vitest/config';

export default defineConfig({
  test: {
    environment: 'node',
    fileParallelism: false,
    sequence: { concurrent: false },
    testTimeout: 60_000,
    hookTimeout: 60_000,
    env: {
      NODE_ENV: 'test',
      REQUEST_LOGGING: 'false',
      IMAGE_STORAGE: 'cloudinary',
      IMAGE_UPLOAD_ENABLED: 'false',
    },
    setupFiles: ['./tests/setup.js'],
  },
});
