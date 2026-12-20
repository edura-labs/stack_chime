# Stack Chime

A proposed Flutter package for accessible bottom snackbars that stack without hiding the action the user just took. The intended pub.dev name is `stack_chime`. Design stage only.

## Interaction contract

- Attach one host above the navigator. Position cards above the keyboard, bottom controls and safe area. Use ambient theme, directionality and text scale. Accept custom content and an optional action.
- Show the newest card at the bottom. Stack up to three readable cards when space allows. Queue overflow, coalesce duplicate IDs and offer explicit dismissal. Keep the active action reachable at large text sizes.
- Animate entry, release and stack reflow with short, interruptible transitions. Respect reduced motion. Provide swipe dismissal and a labelled close button. Restore focus after keyboard dismissal.
- Announce new content once. Pause timeout on focus, hover and app background. Keep actionable notices available with accessible navigation. Never depend on a toast for a critical decision.
- Test duplicate IDs, queue order, action callbacks firing once, controller cleanup, screen readers, keyboard insets, RTL, light and dark themes, and reduced motion.

## Release plan

Build an original implementation. delightful_toast is a reference for the experience. Include a runnable example, widget tests, API documentation, changelog and an approved license. Check the name again, run Flutter analysis and tests and a publication dry run before approving a public release. Keep the package independent of application code and branding.
