---
name: systematic-debugging
description: "Use when diagnosing bugs, test failures, or unexpected behaviour — reproducing and minimising, reading the actual error, hypothesis-driven investigation, binary search through code/data/history (git bisect), logging and debugger use, checking assumptions, root-cause vs symptom fixes, and regression tests."
license: MIT
---

# Systematic Debugging

## When to Use This Skill
- A bug whose cause isn't obvious within a few minutes
- Intermittent failures and flaky tests
- Multiple attempted fixes that didn't work

## Process
1. **Read the error fully.** Message, stack trace, logs before the failure. The first error matters more than the last.
2. **Reproduce.** Find exact steps, inputs, environment. Write a failing test or script if possible.
3. **Minimise.** Remove code, data, and steps until the bug disappears; the last thing removed is a strong clue.
4. **Hypothesise.** State one specific, testable cause: "the cache returns stale data because the key omits locale."
5. **Test the hypothesis** with the cheapest experiment that could disprove it.
6. **Fix the root cause**, not the symptom.
7. **Verify** with the reproduction, then add a regression test.

Change one thing at a time. If an experiment's result surprises you, update your model before trying another fix.

## Binary search everything
- **History**: `git bisect start; git bisect bad; git bisect good v1.4.0` then `git bisect run ./repro.sh`.
- **Code**: comment out or short-circuit half the pipeline.
- **Data**: split the failing input in half until one record remains.
- **Config/environment**: diff working vs failing environments (versions, env vars, flags).

## Instrument
- Add logs at boundaries showing actual values and types — not "here".
- Use a debugger with conditional breakpoints for state inspection.
- Compare a working and a failing run side by side.
- For timing bugs, log timestamps and thread/request ids.

## Check assumptions
- Is the code you're reading the code that's running? (build cache, stale deploy, wrong branch)
- Is the input what you think? Print it.
- Is the dependency version what you expect? Check the lockfile.
- Are you in the environment you think you're in?

## Intermittent bugs
- Look for shared state, ordering, timing, randomness, time zones, and concurrency.
- Run the test in a loop (`for i in {1..100}; do … || break; done`), with random seeds logged.
- Add stress (parallelism, slower network) to make it more frequent.

## Rules
- Don't "fix" by adding retries, sleeps, or try/except until you understand the cause.
- Keep notes of what you've tried and observed.
- If stuck for long, explain the problem out loud or in writing — gaps in the explanation reveal gaps in understanding.
