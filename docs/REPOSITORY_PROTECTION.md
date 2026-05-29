# Repository Protection

Recommended settings for this repository:

- Public repository with issues enabled and wiki disabled.
- Squash merge only.
- Delete branches after merge.
- Auto-merge enabled.
- GitHub Actions workflow token set to read-only by default.
- Vulnerability alerts and automated security fixes enabled.
- Main branch protection:
  - Require `validate`.
  - Require one approving review.
  - Dismiss stale reviews.
  - Require conversation resolution.
  - Require linear history.
  - Enforce administrators.
  - Block force pushes and branch deletion.

