# P0-05: GitHub Actions for RuboCop, RSpec, Brakeman and bundler-audit

## 1. Goal
Every push and pull request runs the four checks.
Source: BUILD_PLAN "Phase 0".

## 2. Plan
1. Write `.github/workflows/ci.yml`.
2. Run its commands on a clean copy with an empty Postgres.
3. After Arjun's OK, push to GitHub and watch the first run. Tick the task only when green.

## 3. Done
- `.github/workflows/ci.yml`: one job with RuboCop, Brakeman, bundler-audit and RSpec, Postgres 18.
  Runs on pull requests and on pushes to `master` or `main`.

## 4. Decisions
- One job: the app is small, so installing gems once is faster than four jobs.
- Kept Rails' `bin/brakeman --ensure-latest`: CI fails when a newer Brakeman is released.
- `gateway/` is not checked yet; add it with its Phase 2 code and tests.

## 5. Checks
- The workflow's commands on a clean copy with an empty Postgres 18, in the dev image: all exit 0.
  RSpec 2 examples, 0 failures. Brakeman and bundler-audit found nothing.
- Not checked: the workflow itself on GitHub (actions, caching, service container).

## 6. Problems
None.

## 7. Left to do
GitHub repository and commit email from Arjun, then push, watch the first run and tick BUILD_PLAN.
