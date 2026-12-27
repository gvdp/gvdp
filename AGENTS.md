# Agent guidelines

## Tooling and CI

- Put CI checks in `package.json` scripts and call those from the workflow, so they can also be run locally. Pin the tools they use to an exact version.
- Prefer a standard npm tool over custom shell or Python in a workflow (e.g. `start-server-and-test` instead of a `curl` wait loop), so there is less code to maintain.

## UI

- Don't use emoji as icons or decoration. Where an icon is needed, use a plain inline SVG with `stroke="currentColor"`, so it follows the theme's colours.
- Mention a keyboard shortcut in the tooltip of the control it triggers, not as visible text on the page, to keep the UI minimal.
