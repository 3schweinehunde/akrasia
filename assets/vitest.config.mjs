// JavaScript tests (#16): `npm test` here, also run by `mix precommit` (#71).
// jsdom stands in for the browser; ECharts is mocked in the tests.
import {defineConfig} from "vitest/config"

export default defineConfig({
  test: {
    environment: "jsdom",
    include: ["js/**/*.test.js"],
  },
})
