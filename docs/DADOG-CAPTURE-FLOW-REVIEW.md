# Dadog capture flow — source-only review

Stacked on draft PR #67, not the documentation-only default branch. This review candidate organizes existing captures without adding another task store or restarting the retired DevonStation production roadmap. No production changes authorized.

Home displays six exclusive counts from existing owner-local drafts and selected Today focus. Each lane opens the matching Noise Filter; All opens the full capture list. Archived takes precedence; Routed locally remains an additional filter. No new storage, network calls, permissions, personal fixture data, Knowledge connection or external actions. Existing legacy area and storage contracts stay unchanged.

Acceptance: exact-head tests, hosted build, public-source scan and responsive browser interaction with fictional fixtures. Test actual lane clicks, reclassification, focus, and empty states. No merge or deployment before existing identity, recovery, review and device acceptance gates. Private writeback is not part of this change.

## Follow-up acceptance increment

Filter navigation now resets the result view and places keyboard focus on its selected filter. Reclassification or deselecting focus returns keyboard focus to the filter when the original control disappears. Capture saves show the full list rather than inheriting a filter that can hide the saved record; edits have distinct feedback.

The existing integrated browser harness now directly exercises every Home lane and corresponding result count, checks focus and touch targets, moves a selected item to Parked, restores it, creates a draft from a filtered view, and checks responsive overflow at 320, 390 and 1440 pixels. These are synthetic checks, not physical device or production acceptance.
