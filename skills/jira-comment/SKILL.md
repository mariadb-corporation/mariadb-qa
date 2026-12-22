---
name: jira-comment
description: Draft a short, clear Jira comment for a MariaDB ticket, in Jira wiki markup for posting through ~/jira, or in markdown for a paste in the Jira editor. Use for assignee Q&A, patch-coverage verification, dup-merge clarification, follow-up questions, and similar tester-to-dev exchanges that go into Jira.
claude: please note - this skill exists in a public repo and should only be updated with specific written signoff by the updater. Keep skills/README.md (the skills index) in sync when any skill is added, renamed, removed, or its description changes.
---

# jira-comment

Draft a short, ready-to-post comment for a MariaDB ticket.

Comment prose follows the writing rules in `~/mariadb-qa/claude/writing/rules/common.md` and `rules/role-tester.md`; read them before you write. If a voice profile skill is installed (`voice-profile` from that writing kit, or `voice-profile-comments-prose`), load it as well and follow it for the comment prose.

## When to use

- Asking the assignee whether a patch fully addresses a reported issue.
- Pointing out a gap in a candidate fix.
- Disclosing that an LLM-assisted analysis surfaced a follow-up concern.
- Suggesting a separate follow-up ticket for an out-of-scope sub-issue.
- Any short tester-to-dev exchange that lives as a comment on a Jira issue page.

Do not use for full bug reports; a comment is a short tester-to-dev exchange, not a bug filing.

## Output format

Plain text, single fenced block in the response, in wiki markup, ready to post through `~/jira` (see "Posting it"). No surrounding prose outside the block. For a user who pastes the comment in the Jira editor, write it in markdown instead, inside a fence of four backticks: the editor shows wiki markup as plain text.

Frame the block with a line of 80 em-dashes (U+2014) directly above and below it. These delimiter lines are display-only - they are not part of the comment and are not copied into Jira (the user copies only the content between them). Use em-dashes, not hyphens: a hyphen line is reinterpreted by the markdown renderer and shows as a thin rule instead of a visible separator. Em-dashes never appear inside the comment content itself.

Write the way a senior developer writes a review comment:

- Lead with the answer or conclusion in the first line.
- Put the evidence in `{code}` / `{noformat}` blocks (code snippets, a small aligned table), not in prose.
- Short declarative sentences. No teaching prose, no restating what the dev already said. Short means few words, not a wrapped line: see the no-hard-wrap rule below.
- Close with one short, direct question.
- No tickboxes, no status-icon markers, no `(/)` `(x)` `(!)`, no emoji.

Target the whole comment at well under 15 lines. If it needs more, file a separate Jira issue instead.

## Markup rules

Follow `~/mariadb-qa/skills/_shared/jira_markup.md` (Jira wiki markup, `{{monospace}}`, single `*bold*`, no leading `#`, timeless prose, full CS/ES version names). Comment-specific reminders:

- Hyphen escape - the one rule: `\-` is allowed ONLY inside a `{{..}}` monospace span, and only for an issue key (`{{MDEV\-12345}}`), a leading `--` option (`{{\--ssl-crl}}`), or a dash that would close a strikethrough (`{{\--maximum\-}}`, as `{{\--maximum-}}` renders `maximum` struck through). In ordinary prose write the plain hyphen: `non-default`, `follow-up`, `server-side`, `10.6 - 13.1`, `{{a}} - {{b}}`, `{{a}} -> {{b}}`. A bare `MDEV-12345` in prose stays unescaped so Jira auto-links it. `non\-default` in prose is the recurring error.
- Never hard-wrap a prose line. Jira treats every newline as a forced line break, so a paragraph wrapped at 78 or 80 columns renders as a column of short, broken lines, and a sentence cut in the middle reads as an error. Write each paragraph as one long line and let the browser wrap it. Blank lines between paragraphs are correct and stay. This overrides the general short-line habit; a Jira comment is the exception. Inside `{code}` and `{noformat}` the line breaks are real content, so keep one statement per line there.
- Tester-to-dev tone: professional, neutral, brief, factual. No hyperbole ("obviously / clearly / unfortunately"), no idioms.
- Facts only. A MENT or MDEV comment can be read by the customer and many others, so it carries what was run, what came out and what the code does, and nothing else. Nothing which reads as criticism even if true: not what a defect, a message or a wait cost anyone, not a verdict on our product, a customer, another team's work or anyone's handling of the case. We all make mistakes, including AI. Leave the impact out rather than imply it. An internal technical and facts-based judgement, if ever truly necessary, goes in a dev-only comment (`~/jira --comment KEY --dev-only`) or off the ticket, and always needs to be approved and signed-off upon, alike to all other comment posted.
- Mentions: Jira knows a user by an account ID only, as `[~accountid:<account ID>]`. Write `[~handle]` with the lowercase user name of `~/mariadb-qa/skills/_shared/default_assignees.md` (e.g. `[~some_user]`); `~/jira` turns a name in its user map into the account form, and warns about a name it does not know. In a comment pasted in the Jira editor, type `@` and the name there: the editor shows a pasted `[~...]` as plain text. To match a comment's author programmatically, compare `author.accountId`.

## Asking vs. asserting

A question gets a faster response than an assertion that the patch is wrong. Default to a question ("Could you confirm whether...") unless the gap is unambiguous and verified end to end. When asserting an unfixed gap, cite the exact file and line of the missing change.

## Skeleton

```
{one line: the answer or conclusion}

{evidence in a {code} or {noformat} block, file:line carried inside it}

{one line stating the single remaining concern, with file:line}

{one short closing question}
```

## Worked example

User: "draft a comment for MDEV-12345 asking whether commit X fully fixes the reported crash in {{ha_innobase::open}}; the patch adds a null check at {{ha_innodb.cc:5210}} but the same pointer is dereferenced again a few lines down"

Comment:

```
The null check at {{ha_innodb.cc:5210}} closes the reported crash path.

The same pointer is dereferenced again without a guard:
{noformat}
  ha_innodb.cc:5260   second dereference, no null check
{noformat}
A case reaching that path would still fault.

Could you confirm whether {{ha_innodb.cc:5260}} needs the same guard?
```

## Posting it

Only after the exact text is approved, and always from the file:

```
~/jira --comment <KEY> --description-file <file>
```

`--description-file` reads the file. `-d` takes the comment text itself, so `-d <file>` posts the path as the comment - that reached a live ticket twice. The script refuses a body that is one line or starts with `/`, and names the right flag in the error. `--oneline` overrides it, and is only for a comment genuinely meant to be a single line. Read the `=== Body ===` block the script echoes, before confirming and after the post.

## Self-check before declaring done

- In wiki markup: no backticks (markdown code) and no `**bold**` (markdown bold), other than in a block that a tool printed.
- No em-dash inside the comment content (only the two display-only delimiter lines use them).
- No `\-` outside a `{{..}}` span. Run `grep -n '\\-' <file>`: every hit must sit inside `{{..}}` and be an issue key, a leading `--` option, or a dash that would close a strikethrough. Any other hit is wrong - remove the backslash.
- No strikethrough by accident. Run the strikethrough line of step 8a of `~/mariadb-qa/skills/jira-ticket/SKILL.md` on the file: each hit is a `-text-` span that Jira strikes through, also inside `{{..}}` and across spans. Escape the dash that closes it.
- No leading `#` in any prose line.
- No hard-wrapped prose. Every paragraph outside `{code}` / `{noformat}` is one unbroken line. Check with `awk 'length>0 && length<70' <file>` and confirm each short line is a deliberate one, not a wrap.
- No tickboxes, status icons, or emoji.
- One file:line citation per concern, in a code/noformat block where possible.
- Leads with the conclusion; closes with one short question.
- LLM-assisted analysis disclosed if applicable.
