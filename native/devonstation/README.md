# DevonStation native replacement

This source candidate is the first fixture-backed slice of the native DevonStation replacement. It uses SwiftUI on iPhone, iPad and Mac. The application uses a local research visualizer and three example workspaces. The Software Studio project offers an explicit read-only check of the public DevonStation repository's `main` revision, with the observation time and a link to the exact commit.

## Run locally

Requirements are Xcode 15 or newer, XcodeGen 2.42 or newer, and a simulator or Mac that meets the project settings. The provisional deployment targets are iOS/iPadOS 17 and macOS 14, selected for the shared SwiftUI system views and existing iOS minimum. Device and SDK acceptance is tracked separately.

From `native/devonstation`:

```sh
swift test
xcodegen generate
open DevonStation.xcodeproj
```

Select the **DevonStation** scheme, choose a Mac or simulator and run. For command-line verification:

```sh
xcodebuild -project DevonStation.xcodeproj -scheme DevonStation \
  -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO build
xcrun simctl list devices available
xcodebuild -project DevonStation.xcodeproj -scheme DevonStation \
  -destination 'platform=iOS Simulator,id=<available-device-UDID>' \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO test
```

Exercise Overview → Open lattice, Projects → Long Horizon → Evidence, and Workspaces → Example Studio → Use this workspace. Search in that selected workspace for Long Horizon to check that research records remain outside the search scope. Search for Example review brief and open the synthetic deliverable directly. Select Software Studio and open DevonStation to check the public source observation. The app persists appearance and selected destination/workspace. Workspace documents and evidence receipts are kept off disk.

Use Command–K to open search from a destination or a detail view. Return opens a single match. With multiple matches, select the desired result. Escape closes search with a hardware keyboard. The lattice supports a slider and 15-degree rotation buttons. Option–Left and Option–Right rotate the lattice while its controls are visible.

The lattice enumerates x and y in −2…2 and z in −1…1 in the standard basis. There are 75 points and 170 axis-neighbor connections. The projection is deterministic. The notebook and results explain the finite example, and the compute plan is a local review dialog. Formal proof and cryptographic-security validation require separate evidence.

## Next scoped workflow slice (proposed; not implemented)

Extend the existing Overview, Projects, Research and Workspaces navigation rather than introducing a separate application or competing knowledge store. Use synthetic, public-safe examples only.

- Overview: present at most three actionable outcomes with an explicit finish condition, a capture entry point and a waiting/delegated state. Keep optional interests separate from commitments.
- Projects: show a writing or educational deliverable, its source material, next review action and evidence of completion. Distinguish captured, drafted, reviewed and finished from externally published.
- Research: route an experiment to a reproducible notebook, source revision, assumptions, test results and proof status; show cloud execution as unobserved until an actual receipt is available.
- Workspaces: retain scoped search, explicit scope selection and fail-closed behavior. Private capture and Knowledge synchronization require independently verified authorization, persistence and recovery. Do not treat fixture data as a real user record.
- Delegation: prepare a human-reviewable content or engineering handoff; do not add automatic external publishing, third-party access, spending, or account changes to this slice.

Acceptance: exercise the synthetic capture-to-deliverable journey on iPhone, iPad and Mac; verify search cannot cross the selected scope; demonstrate failure without an authorized Knowledge adapter; distinguish local draft evidence from external execution. Keep existing release gates and legacy data intact.

## Source and recovery boundaries

This slice branches from recovery `main` at `0e482a2c78d695a66f361ab2bed5d0910f05cf75`. That parent keeps the review surface narrow and preserves the guarded mail workflow. Legacy web and iPhone candidates remain in their original history. The native source uses the AGPL-3.0-only license from the recovered app source.

| Legacy area | Disposition |
| --- | --- |
| [Integrated recovery #8](https://github.com/devonalanakins/devon-station/pull/8) and [web candidate #70](https://github.com/devonalanakins/devon-station/pull/70) | Retain the web app and PWA. Review Worker Access verification, owner/scope/project grants and append-only journal for an independently authorized read adapter. The worker's scoped generation and restore rules need compatibility and recovery checks before data movement. |
| [Source identity #67](https://github.com/devonalanakins/devon-station/pull/67) and [iPhone capture #69](https://github.com/devonalanakins/devon-station/pull/69) | Preserve history and conversation archives. The iOS-only conversation schema, write-oriented local persistence and absent verified native CI are incompatible with this slice's read-only workspace contract. The new app inherits the XcodeGen approach and minimum iOS version. |
| [Release boundaries #53](https://github.com/devonalanakins/devon-station/issues/53) | Retain the legacy service, its data and rollback controls. Recoverability and production-version-to-source mapping still require verification. |
| Mail/SMTP, calendar, studio/IDE, companion, social and finance | Preserve historical source and records. These features are parked for this app. |
| Knowledge and Long Horizon | Independent systems with separate read-only interfaces. Their default adapters deny access. Connecting authorized records requires separate identity and scope verification. |

The native example guard is a local fixture boundary. A production adapter must enforce authorization server-side and separately validate credentials, cache partitioning, revocation and errors. The only request implemented is a user-triggered HTTPS GET to the fixed public GitHub branch endpoint. It sends no app credentials or workspace records and rejects redirects. The returned receipt records a branch revision, with CI and deployment status left unobserved.

## Release gates

Before an Apple release, verify exact-head iPhone/iPad journeys and Mac builds, device layout and keyboard/VoiceOver behavior, Dynamic Type, appearance, Reduce Motion, and performance. Before real-data integration, review production identity and scopes, independently restore an approved backup in isolation, rehearse repeatable migration and reconcile scope/counts, verify rollback, then obtain explicit release and cutover approval. The native source review workflow uses read-only permissions and has no deployment step.
