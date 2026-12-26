# Agent guidelines

## Tooling and CI

- Put CI checks in `package.json` scripts and call those from the workflow, so they can also be run locally. Pin the tools they use to an exact version.
- Prefer a standard npm tool over custom shell or Python in a workflow (e.g. `start-server-and-test` instead of a `curl` wait loop), so there is less code to maintain.
