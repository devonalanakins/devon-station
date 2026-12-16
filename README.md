<p align="center"><img src=".github/assets/readme-hero.svg" alt="DevonStation project illustration" width="100%" /></p>

# DevonStation

DevonStation is a retired standalone personal workspace project. This repository preserves the public-safe engineering source and review history. Dadog is the working interface for personal planning and coordination.

## Retirement status

- The standalone product roadmap is closed. The [native SwiftUI draft](https://github.com/devonalanakins/devon-station/pull/71) and [Dadog Core draft](https://github.com/devonalanakins/devon-station/pull/67) remain available as engineering history.
- Operational cutover remains open. The [retirement checkpoint](https://github.com/devonalanakins/devon-station/issues/53) tracks record recovery, mailbox dependencies, and the steps required before taking the legacy service offline.
- Use synthetic fixtures for any recovery or review work. Keep exported data and recovery material in the authorized private storage.

## Import criteria

1. Locate the authoritative current source and deployed revision, including authentication, storage, and backup dependencies.
2. Prepare a reviewed export that excludes credentials, databases, personal notes, account tokens, snapshots, and private workspace data. Review Git history as well as the working tree before any public push.
3. Preserve relevant source lineage and third-party attribution. Verify licensing rights before publishing recovered code.
4. Run standalone builds, tests, security checks, and mobile/browser verification.
5. Confirm production ownership, backups, rollback, and access boundaries before switching deployments. Never enable two competing deployers.

Development continues on the existing source until a verified cutover. Do not replace the working application with a newly generated skeleton.

Portfolio context: [Devon Alan Akins](https://github.com/devonalanakins/anevum) · [October 2026 historical source handoff](https://github.com/devonalanakins/anevum/blob/main/handoffs/ANEVUM.OPS.PACKAGE.2026-10-30.002.md). DevonStation is a separate personal system, not an Anevum creative-studio product.
