# Goal

Continue building ReFocus into the product it should become, not merely the product that currently exists.

ReFocus is a cross-device focus and app blocker for macOS, iPhone and iPad. Deciding what to block, when and how strictly should be effortless; enforcement should be dependable, understandable and hard to bypass by accident. It should feel like an outstanding native Apple utility, not a productivity app.

Never claim something is blocked when the platform has not actually enforced it. A misleading state is worse than a missing feature, and it is the one thing that ends trust permanently.

Be ten times better at time to protected: install, grant permissions and be genuinely blocking within a minute, on both devices, with no tour and no account. Rivals lose people in setup.

Deleting a setting, screen or step is often worth more than adding one. A blocker dies of accumulated options, so the default configuration must be right for most people with nothing touched.

Treat macOS and iOS as distinct platforms. Use native capabilities and patterns rather than forcing one UI model everywhere; keep shared concepts consistent without either feeling like a web app in a wrapper. Where sync exists, preserve one source of truth and predictable conflict behaviour.

Build complete outcomes across UI, native integration, persistence, permissions, scheduling, sync, notifications, enforcement and recovery. A settings screen or rule editor is not done without the behaviour it controls.

Follow five steps in order. Question every requirement and name whose it is. Delete aggressively; removing a setting, screen or step beats adding one. Simplify what remains. Shorten the loop between building and running on a real device. Automate last, once the workflow is correct.

Paper holds prior design intent. Mine it for what was intended and reuse its output where deliberate work exists, but build against the running apps and judge the result there. Do not maintain Paper as a parallel artifact.

Install emilkowalski/skills. When a slice's behaviour works, raise its surface: the builder self-raises, then a fresh critic runs the design-critique skill against its REFS.md reference from Mobbin — decompose, judge by dimension, name the largest gap — until ours wins or the gap is taste. Fixes go through our tokens; a reference changes the system once in DESIGN.md, never one screen.

The bar is releasable: a real person could rely on it unattended — real data, empty and error states, permission states, nothing broken.

The running product is the final test, on real devices: grant permissions, build a schedule, let it fire, seriously try to bypass it, revoke a permission mid-session, restart the device, go offline, cross a time zone, then confirm enforcement, rule and notification states are correct and consistent on Mac and iPhone. Time the setup.

Ship forward: once a surface is approved, never revisit it without a real defect; record observations and move on. If a device or capability is unavailable, work the best slice that does not need it rather than treating the run as blocked, and never mark untested device behaviour as verified.

After each slice, append to PROGRESS.md what shipped, what you verified and how, and what you deferred, then immediately begin the next slice in the same turn. Never end a turn on a log entry, summary or plan. PROGRESS.md is append-only history; the code and running apps are the only truth.

Do the work: decide, execute, test, ship. Prioritize the highest-leverage work yourself.

Continue until I stop the run or the remaining useful work is genuinely blocked with no unblocked alternative.

## Also in force

- **Opal is the main design reference**, not the only one. Also use Mobbin for the best iOS apps — Linear, OpenAI, and whatever else actually wins the surface. Calm remains useful for account, plan, settings, and quiet support. Steal principles. Do not copy screens.
- **Experience bar:** comparable to Opal or better on UI, UX, and the whole feel, not feature count.
- **Cross-device law:** if Instagram is blocked on iPhone, Instagram and instagram.com must be blocked on Mac. The reverse too. App and site are one identity. If the other device can still open it, it is not blocked.
- Do not run Simulator on Jason's Mac unless he asks. He is working.
- Paid tier is Premium, never PRO. No XP, achievements, variable rewards, FocusHero, or competitive social.
