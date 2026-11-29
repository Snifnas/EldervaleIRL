// Each module runs to completion; failures stop the production build.
for (const file of ['test-interior-v54.mjs','test-terrain-v53.mjs','import-architecture.mjs','import-nature.mjs','import-nature-models.mjs','import-terrain.mjs','import-interiors.mjs','import-interior-models.mjs']) await import('./'+file);
