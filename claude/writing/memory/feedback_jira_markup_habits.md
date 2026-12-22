---
name: feedback_jira_markup_habits
description: Jira-bound text is written in the right markup from the first line, markdown for a paste in the Jira editor and wiki markup for a post through the REST API. Every identifier in monospace, every code block with a language tag, no bold and no headers, never open a prose line with #, and escape a hyphen only inside a {{..}} span.
metadata:
  type: feedback
---

Write text bound for Jira in its own markup from the first line. The way it gets into Jira decides which one:

- Pasted in the Jira editor: markdown. The editor shows wiki markup as plain text.
- Posted through the REST API version 2, as the ~/jira script of mariadb-qa does: wiki markup.

Do not write one and convert afterwards. A conversion loses detail and is easy to forget. The rules below use the wiki forms. In markdown, `x` takes the place of {{x}}, a ``` block with a language tag takes the place of {code:lang}, and a ``` block under a bold title line takes the place of {noformat:title=...}.

**Wrap in {{..}}** every function name, SQL statement or token, system variable, constant, type, identifier, option and file:line. A whole inline statement is wrapped too: {{SET GLOBAL x = 1}}. A function followed by a location wraps both: {{find_user}} ({{sql_acl.cc:15740}}). Plain prose words stay unwrapped. Inside a {code} block nothing is wrapped. A letter straight after a closing }} is a parse error, so write {{THDs}} and never {{THD}}s.

**SQL keywords and data types in UPPERCASE**, always: {{SELECT}}, {{VARCHAR}}, {{FOREIGN KEY}}. Identifiers keep their real case. Quoted output, a stack or someone else's DDL stays byte-exact.

**Blocks.** {code:lang} with a language tag, always. SQL and a test file go in {code:sql}. Logs, stacks, diffs and aligned tables go in {noformat}. A block of run output carries the build version as its title: {noformat:title=CS 11.4.5 ... (Debug)}.

**No bold, no headers.** A labeled point is a "* " bullet line opening with the label. Never h1., h2. or h3., and never *bold* around a label or a sentence.

**Never open a prose line with #, * or ||.** Jira parses it as a list item or a table row. Rephrase so the line opens with a word.

**The hyphen escape** \- is allowed only inside a {{..}} span, and only for an issue key ({{MDEV\-12345}}, {{MENT\-1234}}), a leading -- option name ({{\--ssl-crl}}, one backslash, inner hyphens bare), or a dash that would close a strikethrough ({{\--maximum\-}}). Ordinary prose always takes the plain hyphen: "non-default", "10.6 - 13.1", "{{a}} -> {{b}}". A bare issue key in prose stays unescaped, so Jira links it. Markdown takes no escape at all: the editor shows the backslash.

**Check before posting:**

    grep -nE '^h[1-6]\.' <file>       # headers: none
    grep -nE '^#' <file>              # lines opening with #: none
    grep -nE 'MDEV\\-|MENT\\-' <file>  # an escaped key outside {{..}}: none
    grep -n '\\-' <file>              # every hit sits inside a {{..}} span; markdown: none

**Why:** the tracker runs Jira Cloud. Its editor reads pasted text as markdown, and its REST API version 2 takes wiki markup. A text in the wrong one shows its markup to the reader, a stray # turns a line into a header or a list item, and every over-escaped hyphen shows its backslash.

**How to apply:** know how the text gets into Jira before the first line, and ask when it is not clear. Run the checks before declaring the text ready.

Related: [[reference_jira_markup]], [[feedback_paste_ready_text_clean]].
