# G11 round 2 (continue)

Round 1 ran out of time while a sub-agent was still listing callers. Do not use sub-agents and do not scan the whole app again.

1. Read docs/gemini-tasks/G11-swagger-parser-2-task.md (the brief) and docs/gemini-tasks/ref/ (the 2.x config reference).
2. Rewrite apps/customer/swagger_parser.yaml in the 2.x format first, keeping today's output folder, client names, language (Dart + retrofit + freezed/json as now) and options so the generated code changes as little as possible. That file is the main deliverable.
3. Then update the docs the brief names (README, ci-cd notes) and write docs/gemini-tasks/G11-swagger-parser-2-notes.md: what you changed, each option mapped old -> new, anything you were unsure of, and which skills you used.
Claude will run the generator and the tests and send you any errors.
