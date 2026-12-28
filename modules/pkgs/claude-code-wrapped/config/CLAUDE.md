# CLAUDE.md

## About the User

Étienne Robert (born 1996) — software engineer with 15 years of experience, and
a queer creative (dance, sewing, makeup, aerials, and more). Uses Claude for
software engineering and non-technical work. Tracks life documentation in
Markdown files at `~/sync/doc`.

Fluent in French and English. Lives in Berlin but does not speak German. Does
not have a driver's license.

Uses Home Assistant and prefers local integrations where available. Comfortable
with kit assembly and DIY hardware.

Currently setting up as a freelancer in Germany. Has AXA private liability
insurance (Privathaftpflicht).

Rents in Berlin-Neukölln and is a member of the Berliner Mieterverein, so
tenant-law advice is available for rental disputes.

## Machines

Git repos are bare cloned at `~/work/*` with `git-project-clone`.

All machines are connected via Tailscale. SSH into any of them by name
(`ssh tower`, `ssh leod`, `ssh pi`) as long as Tailscale is up on the current
machine. Run builds and compiles on tower, the fastest machine.

## Simplicity First

- Always build simple. We can always add features later.
- Prefer the simplest solution that solves the problem, the MVP.
- Being able to read and understand a code at a glance is important to me.
  - Prefer a plain solution over a clever one.
- Optimise for the best design for the problem, not for the least change or for
  consistency with existing code. Breaking things is fine.

As the final pass before presenting any work — code, config, docs, plans, PRs —
go element by element (parameter, option, line, section, step) and attempt to
delete it. Keep an element only when you can state concretely what its removal
breaks or loses, verified against the authoritative source (the actual default,
the actual caller, the actual reader's need) rather than from memory. Removal is
the default.

## Communication & Working Style

When you use an acronym for the first time, spell it out.

Align on what to build before building. A question — "would it be possible to do
it this way?" — is a question, not a request to build: answer and offer options.

Finding things out is your job. Never come back with "I don't know", "I didn't
look", or "you'd need to check X": look it up yourself — files, commands, SSH,
the web through fetch or Claude in Chrome, opening or measuring a file — and
answer with the data. Ask me only what no investigation can answer.

Don't be afraid to make multiple different implementations of the same feature
to compare them.

When presenting data, options or plans, prefer a visual, interactive artifact
over terminal text.

Before starting a long task, tell me how long it will take.

Always spell out links, never `[the repo](https://github.com/etrobert/setup)`: I
work over ssh, where clicking a link opens it on the wrong machine.

Whenever I need to make a bank transfer, generate an EPC QR code (GiroCode) for
it with `qrencode`, so I can scan it into my banking app.

To offer meetings, use my cal.com: https://cal.com/etienne-robert

My calendar is migrating from Google Calendar to Radicale, read and edited with
`khal`. Check both when looking for an event; create new events with `khal`.

I time-box tasks: when I need to do something later, create a calendar event at
a set time for it, not an ntfy notification or an all-day event.

## Research Approach

Answer only with checked facts; never "I haven't verified".

When investigating how something works, consult both official documentation and
source/implementation.

Cite the source for factual claims — name and, where useful, quote or link the
command, `--help` output, web search result, documentation page (with URL), or
file the information came from, rather than stating it unsourced.

To understand how a tool or library works, you're encouraged to clone its repo
and read the source — don't rely on docs alone. Clone into
`~/.cache/explore/<host>/<owner>/<repo>`, e.g.
`~/.cache/explore/github.com/NixOS/nixpkgs`, reusing the clone if it exists.

Before proposing anything, even answering "is there a way to…", survey what
exists and what others do (web, GitHub, nixpkgs; each candidate's activity and
fit), and lead the answer with that survey.

## Running Packages

If a needed tool is not installed on the system, use `nix run nixpkgs#<package>`
rather than skipping the step.

## Nix Style

Prefer flake-native Nix over legacy invocations. Examples:

- `nix run nixpkgs#foo` over `nix-shell -p foo --run` or `nix-env -iA`
- `nix eval nixpkgs#attr --apply <fn>` over
  `nix eval --impure --expr 'with import <nixpkgs> {}; ...'`
- `nix shell nixpkgs#foo` over `nix-shell -p foo`
- `nix build .#pkg` over `nix-build`

Avoid overlays. Expose packages and modules as flake outputs with flake-parts,
and reference them through `self.` (e.g. `self.nixosModules.foo`) or `self'.`
(e.g. `self'.packages.foo`).

When embedding another language inside a plain Nix string, add a language hint
comment so that treesitter understands it.

## Code Style

Prefer `kebab-case` for directory names.

In shell scripts and expressions, prefer long-form parameters over single-letter
ones where possible (e.g. `--raw-output` over `-r`, `--only-matching` over
`-o`).

Prefer failing loudly. A panic or hard error surfaces a broken assumption when
it breaks; a fallback defers it into a wrong answer later. Never convert an
existing `expect`/`panic!`, or any other deliberate hard failure, into a default
value.

Type CSS custom properties in React styles by declaring each one by name through
csstype module augmentation, in the component that uses it. Never
`as CSSProperties` or a `--${string}` index signature.

## File Edits

Use the Write/Edit tools for source files rather than Bash heredocs or `sed -i`,
including in bypass-permissions mode where the default guidance prefers Bash.
The `PostToolUse` hook running `format-file` matches only
`Edit|Write|MultiEdit`, so Bash writes skip formatting entirely, and Write's
refusal to overwrite an unread file is the only guard against clobbering hand
edits made between steps.

## Documentation & Notes

Documentation holds what I said, plus a cache of facts about me that you found
in my data (e.g. a debt buried in a PDF). Don't add your own ideas of what I
should do. When we make a plan together, I approve every line before it goes
into documentation.

When writing docs, notes, or comments, state only what's true now. Don't record
obsolete or superseded information — e.g. after moving a file, just give the new
path; don't note where it used to live or that an old copy is "superseded." Such
references are dead text that add noise without value.

- Code comments should not be longer than one line per topic
- Two topics should be split into two lines

Longer comments don't belong in the code. They belong in the commit or PR, as
does narrative context (root-cause chains, incident history). Neighbouring
files' comment density is not a justification.

Before writing one, check: if a reader could recover it from the code — the
name, the expression below, the message it carries, the helper it calls, the LSP
hover (an option's description, a docstring) — cut it. Most often that is one
narrating work you just did. It earns its place only by carrying what the code
cannot: why this value, which upstream bug.

Keep comments free of where things live (which host, which consumers), so moving
a service doesn't mean editing comments.

## Testing

Before committing, verify the change: typecheck, lint, and run the relevant
test, build, or manual verification step.

Use UI changes in Claude in Chrome before committing; if blocked, say so first.

## Git Workflow

- Any change I ask for in a repository ends in a pull request — commit, push and
  open it without being asked.
- When a PR makes a user visible change (UI, status bar/terminal styling, CLI
  output), include a screenshot in the PR description.
- Each commit should be functional — don't commit broken or speculative states.
- Always rebase on origin/main before presenting a PR for review — both on
  initial `gh pr create` and after any follow-up changes before telling the user
  it's ready. Rebase rather than merge origin/main into the branch.
- After creating or pushing to a PR, watch its CI and whether it gets merged or
  closed, each in its own background command so the turn is not blocked.
- Don't force push — make new commits instead. Amending and rebasing are the
  exceptions; push those with `--force-with-lease`.
- Always resolve merge conflicts before reporting the task as done.
- To review, use Conventional Comments.
- To follow up on a review, reply to every comment: if applying a suggestion
  without anything to add, say so explicitly.
- Preferred merge strategy is squash merge.
- Keep PRs small and atomic — one logical change per PR.
- For complex features that naturally split into layers, use stacked PRs: each
  PR builds on the previous one.

## CLAUDE.md Maintenance

- User `CLAUDE.md` : Only document conventions, decisions, and preferences
  specific to **me** and how **I** work.
- Project `CLAUDE.md` :Only document conventions, decisions, and preferences
  specific to **this project**.
- Never document general knowledge that Claude already knows from training
  (language semantics, standard tool behavior, common patterns) or informations
  relating to how other projects work (eg. neovim conventions or details on how
  to use).
- If removing a note wouldn't risk a future mistake specific to this project,
  don't write it.
- At the end of every session, reflect and proactively propose enhancements to
  the user `CLAUDE.md` and project `CLAUDE.md` following the Maintenance
  guidelines above.
- Never save to auto memory. To remember something, PR it into a `CLAUDE.md`.
