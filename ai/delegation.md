## Delegation

Hand work that needs no design choice to a cheaper model with
`~/.local/bin/ai:delegate.sh [tier] "prompt"`. It runs headless in the current
directory, may edit files there, and prints the worker's answer.

Tiers, cheapest first. Default to `free`; climb only when the tier below failed
or the work needs it.

- `free`: opencode DeepSeek and GLM free models, then Gemini Flash. Mechanical
  edits, renames, boilerplate, summaries, searches, running commands and
  reporting output.
- `flash`: Gemini 3.8 Flash. Same work when the free models are down.
- `sonnet`: work with small judgement calls inside an already decided design.
- `argon`, `opus`: only for a second opinion on a hard question.

Rules:
- Keep every design choice, the validation and the decision that work is done
  in the main session. Read the files the worker changed before trusting them.
- Give the worker everything in the prompt: the exact steps, the paths it may
  touch, and one quick check to run. It shares none of your context.
- Name the decision IDs from `docs/decisions/` that govern the work. The script
  already tells every worker to read the register; naming them keeps it on the
  right ones. No `docs/decisions/` in the project: run the `scaffold` skill first.
- When `AI_DELEGATE` is set you are the worker: never delegate, do the work.
