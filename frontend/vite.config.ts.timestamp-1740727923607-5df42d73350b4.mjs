// vite.config.ts
import { svelte } from "file:///mnt/coding/QestBet/THB/frontend/node_modules/@sveltejs/vite-plugin-svelte/src/index.js";
import { defineConfig } from "file:///mnt/coding/QestBet/THB/frontend/node_modules/vite/dist/node/index.js";
import tsconfigPaths from "file:///mnt/coding/QestBet/THB/frontend/node_modules/vite-tsconfig-paths/dist/index.mjs";
import { configDefaults } from "file:///mnt/coding/QestBet/THB/frontend/node_modules/vitest/dist/config.js";
import { viteStaticCopy } from "file:///mnt/coding/QestBet/THB/frontend/node_modules/vite-plugin-static-copy/dist/index.js";
var vite_config_default = defineConfig({
  plugins: [
    viteStaticCopy({
      targets: [
        {
          src: "src/app/App.svelte",
          dest: "static"
        }
      ]
    }),
    tsconfigPaths(),
    svelte({
      hot: !process.env.VITEST
      // disabling Svelte's hot module reload when tests are running
    })
    // used only for compiling svelte components to web components
  ],
  server: {
    port: 5500
  },
  test: {
    // to see how your tests are running in real time in the terminal, add "default"
    // to generate HTML output and preview the results of your tests, add "html"
    reporters: ["default", "html"],
    environment: "jsdom",
    // mocking the DOM API
    globals: true,
    // use APIs globally like jest
    setupFiles: ["src/setup-test.ts"],
    exclude: [...configDefaults.exclude, "e2e/*"],
    // Will call .mockRestore() on all spies before each test. This will clear mock history and reset its implementation to the original one.
    restoreMocks: true,
    coverage: {
      provider: "istanbul",
      // 'istanbul' / 'v8'
      reporter: ["text", "json", "html"],
      statements: 50,
      branches: 50,
      functions: 50,
      lines: 50,
      exclude: [
        "coverage/**",
        "dist/**",
        "packages/*/test{,s}/**",
        "**/*.d.ts",
        "cypress/**",
        "test{,s}/**",
        "test{,-*}.{js,cjs,mjs,ts,tsx,jsx}",
        "**/*{.,-}test.{js,cjs,mjs,ts,tsx,jsx}",
        "**/*{.,-}spec.{js,cjs,mjs,ts,tsx,jsx}",
        "**/__tests__/**",
        "**/{karma,rollup,webpack,vite,vitest,jest,ava,babel,nyc,cypress,tsup,build}.config.*",
        "**/.{eslint,mocha,prettier}rc.{js,cjs,yml}",
        // above is default
        "src/setup-test.ts",
        "src/main.ts",
        "src/mocks/**",
        "src/assets/**",
        "src/lib/**",
        "src/i18n/**"
      ]
    }
  }
});
export {
  vite_config_default as default
};
//# sourceMappingURL=data:application/json;base64,ewogICJ2ZXJzaW9uIjogMywKICAic291cmNlcyI6IFsidml0ZS5jb25maWcudHMiXSwKICAic291cmNlc0NvbnRlbnQiOiBbImNvbnN0IF9fdml0ZV9pbmplY3RlZF9vcmlnaW5hbF9kaXJuYW1lID0gXCIvbW50L2NvZGluZy9RZXN0QmV0L1RIQi9mcm9udGVuZFwiO2NvbnN0IF9fdml0ZV9pbmplY3RlZF9vcmlnaW5hbF9maWxlbmFtZSA9IFwiL21udC9jb2RpbmcvUWVzdEJldC9USEIvZnJvbnRlbmQvdml0ZS5jb25maWcudHNcIjtjb25zdCBfX3ZpdGVfaW5qZWN0ZWRfb3JpZ2luYWxfaW1wb3J0X21ldGFfdXJsID0gXCJmaWxlOi8vL21udC9jb2RpbmcvUWVzdEJldC9USEIvZnJvbnRlbmQvdml0ZS5jb25maWcudHNcIjtpbXBvcnQgeyBzdmVsdGUgfSBmcm9tICdAc3ZlbHRlanMvdml0ZS1wbHVnaW4tc3ZlbHRlJztcbmltcG9ydCB7IGRlZmluZUNvbmZpZyB9IGZyb20gJ3ZpdGUnO1xuaW1wb3J0IHRzY29uZmlnUGF0aHMgZnJvbSAndml0ZS10c2NvbmZpZy1wYXRocyc7XG5pbXBvcnQgeyBjb25maWdEZWZhdWx0cyB9IGZyb20gJ3ZpdGVzdC9jb25maWcnO1xuaW1wb3J0IHsgdml0ZVN0YXRpY0NvcHkgfSBmcm9tICd2aXRlLXBsdWdpbi1zdGF0aWMtY29weSdcblxuZXhwb3J0IGRlZmF1bHQgZGVmaW5lQ29uZmlnKHtcbiAgcGx1Z2luczogW1xuICAgIHZpdGVTdGF0aWNDb3B5KHtcbiAgICAgIHRhcmdldHM6IFtcbiAgICAgICAge1xuICAgICAgICAgIHNyYzogXCJzcmMvYXBwL0FwcC5zdmVsdGVcIixcbiAgICAgICAgICBkZXN0OiAnc3RhdGljJ1xuICAgICAgICB9XG4gICAgICBdXG4gICAgfSksXG4gICAgdHNjb25maWdQYXRocygpLFxuICAgIHN2ZWx0ZSh7XG4gICAgICBob3Q6ICFwcm9jZXNzLmVudi5WSVRFU1QsIC8vIGRpc2FibGluZyBTdmVsdGUncyBob3QgbW9kdWxlIHJlbG9hZCB3aGVuIHRlc3RzIGFyZSBydW5uaW5nXG4gICAgfSksXG4gICAgLy8gdXNlZCBvbmx5IGZvciBjb21waWxpbmcgc3ZlbHRlIGNvbXBvbmVudHMgdG8gd2ViIGNvbXBvbmVudHNcbiAgXSxcbiAgc2VydmVyOiB7XG4gICAgcG9ydDogNTUwMCxcbiAgfSxcbiAgdGVzdDoge1xuICAgIC8vIHRvIHNlZSBob3cgeW91ciB0ZXN0cyBhcmUgcnVubmluZyBpbiByZWFsIHRpbWUgaW4gdGhlIHRlcm1pbmFsLCBhZGQgXCJkZWZhdWx0XCJcbiAgICAvLyB0byBnZW5lcmF0ZSBIVE1MIG91dHB1dCBhbmQgcHJldmlldyB0aGUgcmVzdWx0cyBvZiB5b3VyIHRlc3RzLCBhZGQgXCJodG1sXCJcbiAgICByZXBvcnRlcnM6IFsnZGVmYXVsdCcsICdodG1sJ10sXG4gICAgZW52aXJvbm1lbnQ6ICdqc2RvbScsIC8vIG1vY2tpbmcgdGhlIERPTSBBUElcbiAgICBnbG9iYWxzOiB0cnVlLCAvLyB1c2UgQVBJcyBnbG9iYWxseSBsaWtlIGplc3RcbiAgICBzZXR1cEZpbGVzOiBbJ3NyYy9zZXR1cC10ZXN0LnRzJ10sXG4gICAgZXhjbHVkZTogWy4uLmNvbmZpZ0RlZmF1bHRzLmV4Y2x1ZGUsICdlMmUvKiddLFxuICAgIC8vIFdpbGwgY2FsbCAubW9ja1Jlc3RvcmUoKSBvbiBhbGwgc3BpZXMgYmVmb3JlIGVhY2ggdGVzdC4gVGhpcyB3aWxsIGNsZWFyIG1vY2sgaGlzdG9yeSBhbmQgcmVzZXQgaXRzIGltcGxlbWVudGF0aW9uIHRvIHRoZSBvcmlnaW5hbCBvbmUuXG4gICAgcmVzdG9yZU1vY2tzOiB0cnVlLFxuICAgIGNvdmVyYWdlOiB7XG4gICAgICBwcm92aWRlcjogJ2lzdGFuYnVsJywgLy8gJ2lzdGFuYnVsJyAvICd2OCdcbiAgICAgIHJlcG9ydGVyOiBbJ3RleHQnLCAnanNvbicsICdodG1sJ10sXG4gICAgICBzdGF0ZW1lbnRzOiA1MCxcbiAgICAgIGJyYW5jaGVzOiA1MCxcbiAgICAgIGZ1bmN0aW9uczogNTAsXG4gICAgICBsaW5lczogNTAsXG4gICAgICBleGNsdWRlOiBbXG4gICAgICAgICdjb3ZlcmFnZS8qKicsXG4gICAgICAgICdkaXN0LyoqJyxcbiAgICAgICAgJ3BhY2thZ2VzLyovdGVzdHssc30vKionLFxuICAgICAgICAnKiovKi5kLnRzJyxcbiAgICAgICAgJ2N5cHJlc3MvKionLFxuICAgICAgICAndGVzdHssc30vKionLFxuICAgICAgICAndGVzdHssLSp9LntqcyxjanMsbWpzLHRzLHRzeCxqc3h9JyxcbiAgICAgICAgJyoqLyp7LiwtfXRlc3Que2pzLGNqcyxtanMsdHMsdHN4LGpzeH0nLFxuICAgICAgICAnKiovKnsuLC19c3BlYy57anMsY2pzLG1qcyx0cyx0c3gsanN4fScsXG4gICAgICAgICcqKi9fX3Rlc3RzX18vKionLFxuICAgICAgICAnKiove2thcm1hLHJvbGx1cCx3ZWJwYWNrLHZpdGUsdml0ZXN0LGplc3QsYXZhLGJhYmVsLG55YyxjeXByZXNzLHRzdXAsYnVpbGR9LmNvbmZpZy4qJyxcbiAgICAgICAgJyoqLy57ZXNsaW50LG1vY2hhLHByZXR0aWVyfXJjLntqcyxjanMseW1sfScsXG4gICAgICAgIC8vIGFib3ZlIGlzIGRlZmF1bHRcbiAgICAgICAgJ3NyYy9zZXR1cC10ZXN0LnRzJyxcbiAgICAgICAgJ3NyYy9tYWluLnRzJyxcbiAgICAgICAgJ3NyYy9tb2Nrcy8qKicsXG4gICAgICAgICdzcmMvYXNzZXRzLyoqJyxcbiAgICAgICAgJ3NyYy9saWIvKionLFxuICAgICAgICAnc3JjL2kxOG4vKionLFxuICAgICAgXSxcbiAgICB9LFxuICB9LFxufSk7XG4iXSwKICAibWFwcGluZ3MiOiAiO0FBQWtSLFNBQVMsY0FBYztBQUN6UyxTQUFTLG9CQUFvQjtBQUM3QixPQUFPLG1CQUFtQjtBQUMxQixTQUFTLHNCQUFzQjtBQUMvQixTQUFTLHNCQUFzQjtBQUUvQixJQUFPLHNCQUFRLGFBQWE7QUFBQSxFQUMxQixTQUFTO0FBQUEsSUFDUCxlQUFlO0FBQUEsTUFDYixTQUFTO0FBQUEsUUFDUDtBQUFBLFVBQ0UsS0FBSztBQUFBLFVBQ0wsTUFBTTtBQUFBLFFBQ1I7QUFBQSxNQUNGO0FBQUEsSUFDRixDQUFDO0FBQUEsSUFDRCxjQUFjO0FBQUEsSUFDZCxPQUFPO0FBQUEsTUFDTCxLQUFLLENBQUMsUUFBUSxJQUFJO0FBQUE7QUFBQSxJQUNwQixDQUFDO0FBQUE7QUFBQSxFQUVIO0FBQUEsRUFDQSxRQUFRO0FBQUEsSUFDTixNQUFNO0FBQUEsRUFDUjtBQUFBLEVBQ0EsTUFBTTtBQUFBO0FBQUE7QUFBQSxJQUdKLFdBQVcsQ0FBQyxXQUFXLE1BQU07QUFBQSxJQUM3QixhQUFhO0FBQUE7QUFBQSxJQUNiLFNBQVM7QUFBQTtBQUFBLElBQ1QsWUFBWSxDQUFDLG1CQUFtQjtBQUFBLElBQ2hDLFNBQVMsQ0FBQyxHQUFHLGVBQWUsU0FBUyxPQUFPO0FBQUE7QUFBQSxJQUU1QyxjQUFjO0FBQUEsSUFDZCxVQUFVO0FBQUEsTUFDUixVQUFVO0FBQUE7QUFBQSxNQUNWLFVBQVUsQ0FBQyxRQUFRLFFBQVEsTUFBTTtBQUFBLE1BQ2pDLFlBQVk7QUFBQSxNQUNaLFVBQVU7QUFBQSxNQUNWLFdBQVc7QUFBQSxNQUNYLE9BQU87QUFBQSxNQUNQLFNBQVM7QUFBQSxRQUNQO0FBQUEsUUFDQTtBQUFBLFFBQ0E7QUFBQSxRQUNBO0FBQUEsUUFDQTtBQUFBLFFBQ0E7QUFBQSxRQUNBO0FBQUEsUUFDQTtBQUFBLFFBQ0E7QUFBQSxRQUNBO0FBQUEsUUFDQTtBQUFBLFFBQ0E7QUFBQTtBQUFBLFFBRUE7QUFBQSxRQUNBO0FBQUEsUUFDQTtBQUFBLFFBQ0E7QUFBQSxRQUNBO0FBQUEsUUFDQTtBQUFBLE1BQ0Y7QUFBQSxJQUNGO0FBQUEsRUFDRjtBQUNGLENBQUM7IiwKICAibmFtZXMiOiBbXQp9Cg==
