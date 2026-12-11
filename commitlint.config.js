/** @type {import('@commitlint/types').UserConfig} */
export default {
  extends: ["@commitlint/config-conventional"],
  ignores: [
    (message) =>
      /^chore\(release\): \d+\.\d+\.\d+ \[changelog\] \[skip ci\]\\n\\n/.test(message),
  ],
};
