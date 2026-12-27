# Org guide: projects, teams, people and your own tasks with org.nvim

How to run projects, teams, delegated work and your own tasks with **org.nvim** in this config, from the
first capture to the archived project. The same file is in both configs (`~/.config/nvim` and
`~/.config/nvim-astro-cl`), and so are the keys (see [section 1](#1-keys-with-several-options)).

`<leader>` is `Space`. "In org files" means the key only works in a buffer with an `.org` file.
Everything in sections 2–10 works with your config **as it is now**; section 11 lists optional settings
that make some workflows smoother (not active).

Contents:

1. [Keys with several options](#1-keys-with-several-options)
2. [Your setup in a nutshell](#2-your-setup-in-a-nutshell)
3. [The building blocks (cheat sheet)](#3-the-building-blocks-cheat-sheet)
4. [How to lay out your files](#4-how-to-lay-out-your-files)
5. [Workflow A: capture and process the inbox](#5-workflow-a-capture-and-process-the-inbox)
6. [Workflow B: a big project with subprojects, teams and people](#6-workflow-b-a-big-project-with-subprojects-teams-and-people)
7. [Workflow C: your own standalone tasks, big and small](#7-workflow-c-your-own-standalone-tasks-big-and-small)
8. [Workflow D: managing a team and the people in it](#8-workflow-d-managing-a-team-and-the-people-in-it)
9. [The daily and weekly routine](#9-the-daily-and-weekly-routine)
10. [Finding things: every search at a glance](#10-finding-things-every-search-at-a-glance)
11. [Optional settings (not active yet)](#11-optional-settings-not-active-yet)
12. [Command and key reference](#12-command-and-key-reference)

---

## 1. Keys with several options

The org keys are the same in both configs. Some actions have several keys; use whichever you like:

| Action | Keys (in org files) |
|---|---|
| Next TODO state | `cit`, `<leader>ot`, `<leader>ob`, `<S-Right>` |
| Previous TODO state | `ciT`, `<leader>oT`, `<S-Left>` |
| Set tags | `<leader>o:` |
| Open link / date / footnote at the cursor | `<CR>`, `gx`, `<leader>oO` |
| Tables | `<leader>o\|…` or `<leader>o7…` (`7` = the key of `\|`): `c` create, `r` / `R` insert / delete row, `i` / `I` insert / delete column, `-` line, `s` sort, `f` recalculate, `t` transpose |

---

## 2. Your setup in a nutshell

| What | Value in your config |
|---|---|
| Org directory | `<vault>/org` (vault = `vim.g.dirPkd`) |
| Default notes file (capture target) | `<vault>/org/gtd-actions.org`, opened with `<leader>oo` |
| Agenda files | every `*.org` file under the vault (Linux/macOS), under `<vault>/org` on Windows; archive files (`*.org_archive`) only in the text search (`<leader>oa` `s`) |
| TODO keywords | `TODO` `NEXT` `WAITING` → `DONE` `CANCELLED` (see [3.2](#32-todo-states)) |
| Refile targets (`<leader>or`) | every heading up to level 3 of all org files, shown as `file.org/Parent/Child` |
| New headings (`<M-CR>`, `<C-CR>`, capture `t`, …) | get a `CREATED: [date time]` line; no `SCHEDULED` (`new_entry` in the org plugin file) |
| Marking DONE | adds `CLOSED: [date time]` |
| DONE tasks | headline text and body greyed out and italic; keywords keep their colours |
| Capture templates | `t` = Task (`* TODO …` + `CREATED`), into `gtd-actions.org` |
| Indentation | body, planning lines and drawers are indented under the heading text |
| Freshness | searches and agenda views always see the newest state of open files; an agenda view refreshes itself when you return to it after a change |

Two things to know from the start:

- **The day/week agenda only shows entries with a date** (`SCHEDULED`, `DEADLINE` or an active timestamp
  `<…>`). Undated TODOs show up in the TODO list (`<leader>oa` `t`, `<leader>oN`) and in searches.
- **Done tasks stay where they are** until you archive them (`<leader>o$`). Archive finished projects so
  your files stay small.
- **Archived entries are out of the agenda**: the `*.org_archive` files that `<leader>o$` writes are not
  agenda files, so archived tasks leave the agenda, TODO lists and tag searches. The text search
  (`<leader>oa` `s`) still finds them.

If you're new to org: `:Org tutor` is an interactive tutorial, `g?` in an org file shows all org keys.

---

## 3. The building blocks (cheat sheet)

### 3.1 Headings and structure

A heading is a line starting with stars; more stars = deeper level. Everything below a heading until the
next heading of the same or a higher level is its **subtree**.

| Key (in org files) | Action |
|---|---|
| `<M-CR>` (normal / insert) | new heading (or list item / table row) at the same level |
| `<M-S-CR>` / `<leader>oit` / `<C-S-CR>` | new TODO heading |
| `<C-CR>` / `<leader>oih` | new heading after the whole subtree |
| `<leader>ois` | new subheading |
| `<<` / `>>` | promote / demote the heading |
| `<s` / `>s`, `<M-h>` / `<M-l>` | promote / demote the whole subtree |
| `<M-k>` / `<M-j>`, `<leader>oK` / `<leader>oJ` | move the subtree up / down |
| `<Tab>` / `<S-Tab>` | fold the subtree / cycle the whole file (overview → contents → all) |
| `]]` / `[[`, `][` / `[]`, `g{` | next / previous heading, next / previous sibling, parent |
| `dar` / `dah` | delete the task with sub-tasks / only the task itself (`u` undoes) |
| `<leader>ohd` / `<leader>ohy` / `<leader>ohp` | cut / copy / paste a subtree |
| `<leader>ohn` | narrow: edit only this subtree in its own buffer |
| `<leader>o.` / `gO` | jump to a heading of this file / headings in the location list |

### 3.2 TODO states

| Key | Action |
|---|---|
| `cit` / `ciT`, `<leader>ot` / `<leader>oT`, `<S-Right>` / `<S-Left>` | next / previous state (`TODO` → `DONE` → `NEXT` → `WAITING` → `CANCELLED` → none) |
| `<leader>oS` | pick a state from a list |
| `<C-c><C-t>` | change the state; with fast keys (`TODO(t)`) a key menu |

Your config has these states in **every** org file:

| State | Key in the menu | Meaning |
|---|---|---|
| `TODO` | `t` | to do |
| `NEXT` | `n` | the next concrete step of a project |
| `WAITING` | `w` | waiting for someone or something |
| `DONE` | `d` | done (greyed out, `CLOSED:` line) |
| `CANCELLED` | `c` | dropped (also counts as done) |

- Next TODO state (`cit`, `<leader>ot`) cycles `TODO` → `DONE` → `NEXT` → `WAITING` → `CANCELLED` → none → `TODO`, so a plain
  task is done with one press. To jump straight to one state, use `<C-c><C-t>` or `<leader>oS` and press
  its letter (e.g. `w`).
- Technically these are two sets, `TODO | DONE` and `NEXT WAITING | CANCELLED`; this only matters for
  repeating tasks, which go back to the first state of their set (`TODO` or `NEXT`).
- Nothing asks for a note. To record why (e.g. "waiting for Anna's review"), add one with `<C-c><C-z>`.
- A single file can use other states with a `#+TODO:` line at its top, which wins over the config, e.g.
  `#+TODO: TODO(t) NEXT(n) WAITING(w@/!) | DONE(d) CANCELLED(c@)`: here `@` asks for a note when entering
  the state, `!` logs the time, and `/!` on `WAITING` logs when it ends.

### 3.3 Priorities, tags, properties

| Key | Action |
|---|---|
| `<S-Up>` / `<S-Down>` on a heading, `<leader>o,` | raise / lower / set the priority `[#A]` `[#B]` `[#C]` |
| `<leader>o:` | edit the tags `:work:@anna:` at the end of the heading; in visual mode: one tag for all selected headings |
| `<leader>op` / `<leader>oP` | set / delete a property in the `:PROPERTIES:` drawer |
| `<leader>oxe` | set the effort estimate (`Effort` property, e.g. `2:00`) |
| `<leader>oC` | toggle the column view (a table of the subtree's headings and properties) |

**Tags are inherited**: a tag on a project heading applies to every heading below it in searches. Tags may
contain letters, digits, `_`, `@`, `#`, `%` (no `-`). A useful convention:

| Tag | Meaning |
|---|---|
| `:@anna:` | a person (owner or contact) |
| `:#backend:` | a team |
| `:project:` | marks a project heading |
| `:meeting:`, `:1on1:` | kind of entry |

**Properties are not inherited** (in your config), so a property only describes its own heading.

### 3.4 Dates

| Key | Action |
|---|---|
| `<leader>os` | `SCHEDULED:`: when you plan to work on it (shows in the agenda from that day on) |
| `<leader>oD` | `DEADLINE:`: when it must be done (shows in the agenda 14 days before) |
| `<leader>oi.` / `<leader>oi!` | insert an active `<…>` / inactive `[…]` timestamp |
| `<S-Right>` / `<S-Left>`, `<S-Up>` / `<S-Down>` on a date | shift the day / the part under the cursor |

The date prompt understands: `.` today, `+3d`, `+2w`, `fri` (next Friday), `+2fri`, `15` (the 15th),
`2027-01-15`, `w39`, `14:00`, `10:00-11:30`, `fri 2pm`.

Repeating tasks: `<2026-12-28 Mon +1w>` (weekly). Marking it DONE moves the date one week on and resets
the state. `++1w` keeps the weekday even after a long break, `.+1w` = one week after you finished.

### 3.5 Lists and checkboxes

A heading's body can hold checklists for small steps that don't need their own heading:

```org
** TODO Prepare release notes [1/3]
   - [X] collect merged PRs
   - [ ] write summary
   - [ ] send to team
```

| Key | Action |
|---|---|
| `<C-Space>` (also `<leader>zt`) | toggle the checkbox |
| `<CR>` in insert mode | continue the list (on an empty item: end the list) |
| `[/]` or `[%]` in a heading | progress cookie: counts checkboxes or child TODOs; updated automatically (`<leader>o#` forces it) |

### 3.6 Links and IDs

| Key | Action |
|---|---|
| `<leader>ols` | store a link to the heading under the cursor |
| `<leader>oli` / `<leader>olL` | insert a link (picks the stored ones) / insert the last stored link |
| `<leader>olI` | give the heading a unique `ID` (links via ID survive renames and moves) |
| `<CR>` / `gx` / `<leader>oO`, `<C-c>&` | follow a link / jump back |

Links: `[[file:other.org::*Heading]]`, `[[id:2c4f…]]`, `[[https://…][text]]`. Use ID links for
dependencies between projects ("blocked by [[id:…][DB schema]]").

### 3.7 Refile and archive

| Key | Action |
|---|---|
| `<leader>or` | refile: move the subtree under another heading (picker of targets) |
| `<leader>oR` | copy the subtree to a target, keep the original |
| `<leader>o$` | archive the subtree into `<file>.org_archive` |
| `<leader>ohA` | toggle the `ARCHIVE` tag (stays in place, folded, out of searches) |

Refile targets are all headings up to level 3 of every org file (and the current file), shown as
`file.org/Parent/Child/`; type a few letters of the file or heading. Typing `proj.org/Project Alpha/New
heading` creates the missing heading `New heading` (after asking).

### 3.8 Clocking (time tracking)

| Key | Action |
|---|---|
| `<leader>oxi` / `<leader>oxo` / `<leader>oxq` | clock in on the heading / clock out / cancel the clock |
| `<leader>oxj` | jump to the clocked task |
| `<leader>oxd` | show the clocked time next to each heading |
| `<leader>oxr` | insert or update a clock report table (`#+BEGIN: clocktable`) |

---

## 4. How to lay out your files

All files under the vault are agenda files, so any layout below is searchable everywhere. Pick one; they
can be mixed.

### Option 1: one file per area (recommended start)

```
org/gtd-actions.org     inbox + your own standalone tasks (capture target, <leader>oo)
org/projects.org        one level-1 heading per project
org/team.org            one level-1 heading per person + team topics
org/meetings.org        meeting notes (or inside the projects)
org/someday.org         ideas, maybe later
```

Good for: up to ~10 active projects. Refiling within one file works out of the box; everything for a
person or a project is one `<leader>oF` away.

### Option 2: one file per big project

```
org/gtd-actions.org
org/proj-alpha.org      #+TITLE: Project Alpha, #+CATEGORY: Alpha
org/proj-beta.org
org/team.org
```

Good for: big projects with many subprojects, many people, long lifetimes. Each file has its own
`#+CATEGORY:` (shown at the left of agenda lines, filterable with `<` in the agenda) and can have its own
`#+TODO:` and `#+TAGS:` lines. A finished project = archive the file or move it to an `archive/` folder.

### Option 3: everything in one file

Simple, but big files get slow to scroll and fold. Only for small setups.

### Recommended top of every org file

```org
#+TITLE: Project Alpha
#+CATEGORY: Alpha
#+TAGS: { @anna(a) @ben(b) @carla(c) } #backend #frontend project meeting
#+STARTUP: overview
```

- `#+TAGS:` gives each tag a key in the tag menu; `{ … }` makes them mutually exclusive (one owner per
  task). Drop the braces if a task can have several people.
- `#+STARTUP: overview` opens the file folded (your global default is "show everything").

---

## 5. Workflow A: capture and process the inbox

**Goal:** never lose a thought; decide later where it goes.

1. **Capture** (anywhere in Neovim): `<leader>oc` then `t`. Type the task, finish with `<C-c><C-c>`
   (or `<leader>ow`), abort with `<C-c><C-k>`. It lands at the end of `gtd-actions.org` as
   `* TODO … / CREATED: […]`.
   - With text selected in visual mode, the selection goes into the capture.
   - `<C-c>c` does the same as `<leader>oc`.
2. **Process** (daily, 5 minutes): `<leader>oo` opens `gtd-actions.org`. For each new entry decide:

   | Decision | Do |
   |---|---|
   | done in 2 minutes | do it, mark it DONE (next TODO state) |
   | your task with a date | `<leader>os` (schedule) and / or `<leader>oD` (deadline) |
   | belongs to a project | `<leader>or`, type part of the project name, `<CR>`: moves it under that heading |
   | someone else's job | delegate (see [8.2](#82-delegate-a-task-and-follow-it-up)) |
   | not now | move to `someday.org`, or tag `:someday:` |
   | not at all | `dar` (delete) or mark `CANCELLED` |

3. **Check** that the inbox is empty and everything is either dated, in a project, or delegated.

---

## 6. Workflow B: a big project with subprojects, teams and people

### 6.1 Set it up

Create the project (in `projects.org` or its own file, see [section 4](#4-how-to-lay-out-your-files)).
Structure: project → subprojects / workstreams → tasks → checklists.

```org
* Project Alpha: new customer portal [2/7]                       :project:
  DEADLINE: <2027-06-30 Wed>
  :PROPERTIES:
  :ID:       alpha
  :COLUMNS:  %40ITEM %TODO %TAGS %DEADLINE %Effort{:}
  :END:
  Goal: … · Sponsor: … · Success = …
** Milestones
*** TODO M1: design approved
    DEADLINE: <2027-02-15 Mon>
*** TODO M2: beta live
    DEADLINE: <2027-04-30 Fri>
** Backend [1/3]                                                 :#backend:@anna:
*** DONE API design
*** NEXT DB schema
    :PROPERTIES:
    :Effort:   3:00
    :END:
*** TODO Load tests
    Blocked by [[id:alpha-db][DB schema]]
** Frontend [1/2]                                                :#frontend:@ben:
*** DONE Wireframes
*** WAITING Style guide from design agency
    - State "WAITING"    from "TODO"  [2027-01-10 Sun 09:12] \\
      agency promised it for 20 Jan
** Decisions
*** [2027-01-08 Fri] Use PostgreSQL, not MySQL                   :decision:
** Meetings
*** [2027-01-12 Tue] Kick-off                                    :meeting:
    - attendees: Anna, Ben, Carla
    - [ ] Ben: share wireframes
```

How to build it with keys:

1. `<M-CR>` for the project heading, `<leader>o:` for the tag `project`, `<leader>oD` for the final deadline.
2. `<leader>ois` for each subproject, `<M-CR>` for siblings. Tag each subproject with its team and owner
   (`:#backend:@anna:`): **tags are inherited**, so every task below counts as Anna's / backend's.
3. Tasks with `<M-S-CR>` (TODO heading) under the subprojects; mark the next step of each subproject
   `NEXT` (`<C-c><C-t>` `n`).
4. Put `[/]` at the end of the project and subproject headings for progress counts.
5. Milestones get a `DEADLINE` (`<leader>oD`), so they appear in the agenda in time.
6. Estimates: `<leader>oxe` on tasks, then `<leader>oC` on the project heading shows a table with
   the summed effort (the `%Effort{:}` column sums it up).
7. Dependencies: `<leader>olI` on the blocking task (creates an ID), `<leader>ols`, then
   `<leader>oli` in the blocked task. Or put the steps in order and use `ORDERED` (needs the option in
   [section 11](#11-optional-settings-not-active-yet) to be enforced).

### 6.2 Assigning work to people: three options

| Option | How | Search for Anna's open work | Pros | Cons |
|---|---|---|---|---|
| **A. Person tags** (recommended) | `:@anna:` on the task or subproject | `<leader>oa` `m` → `+@anna/!` | inherited by sub-tasks; tag menu with keys; agenda filter `\` | one more tag per heading |
| B. Owner property | `<leader>op` → `OWNER` → `Anna` | `<leader>oa` `m` → `OWNER="Anna"/!` | visible in column view as a column | not inherited: every task needs it |
| C. People as keywords | `#+TYP_TODO: Anna Ben Carla \| DONE` at the top of the file, then the keyword is the person (`** Anna Load tests`) | `<leader>oa` `T` → `Anna` | very compact, the owner is the first word | no TODO/NEXT/WAITING states in that file |

For teams, use the same idea with team tags (`:#backend:`), usually on the subproject heading.

### 6.3 Run it

Weekly per project (or in the project meeting):

1. Open the project: `<leader>of`, type its name, `<CR>`; `<S-Tab>` for the overview.
2. Check the progress cookies (`[2/7]`) and the milestones.
3. Every subproject has exactly one `NEXT`? Stuck subprojects (no `NEXT`/`TODO`) show up in
   `<leader>oa` `#` once `stuck_projects` is set (see [section 11](#11-optional-settings-not-active-yet)).
4. Who is behind? `<leader>oa` `m` → `+project/WAITING` for everything you wait for.
5. Column view (`<leader>oC`) on the project heading: owners, deadlines, effort at a glance; `e` edits a
   cell, `q` closes it.
6. Meeting notes: under `** Meetings`, a heading with an inactive date (`<leader>oi!`). Action items as
   checkboxes for small things, as TODO headings with a person tag for real tasks (they then appear in
   that person's searches).
7. Decisions: under `** Decisions`, one heading each, tag `:decision:`; find all decisions with
   `<leader>oa` `m` → `+decision`.

### 6.4 Status report

| Need | How |
|---|---|
| Open tasks of one project | `<leader>oa` `<` (restrict to the current file / subtree, on the project heading), then `t` |
| Everything of one team | `<leader>oa` `m` → `+#backend/!` |
| Progress overview | `<leader>oC` on the project heading (column view) |
| Time spent | `<leader>oxr` on the project heading: clock table of the subtree |
| Hand it out | in an agenda view `<C-x><C-w>` → `status.html` / `.txt` / `.pdf`; or `:Org export` (`<leader>oe`) the subtree to HTML / PDF / Markdown |

### 6.5 Close it

1. Remaining tasks: `DONE`, `CANCELLED` (asks for a note), or refile them elsewhere.
2. Mark the project heading `DONE` (adds `CLOSED`).
3. `<leader>o$` on the project heading: moves the whole project to `<file>.org_archive` (still found by
   searches, see the note on archive files in [section 2](#2-your-setup-in-a-nutshell)). For a project file: move the file to an archive folder
   outside the vault's `org/`, or archive its top headings.

---

## 7. Workflow C: your own standalone tasks, big and small

### Small tasks (minutes to an hour)

- Live in `gtd-actions.org` as plain `* TODO` headings (capture `t` puts them there).
- Give a date only if it matters: `<leader>os` "do on", `<leader>oD` "due by". Undated small tasks are
  your "anytime" list: `<leader>oN` (picker of open TODOs) or `<leader>oa` `t`.
- Group with tags: `:@phone:`, `:@computer:`, `:errand:`, `:15min:`; then
  `<leader>oa` `m` → `+@phone/!` gives "calls I can make now".
- Recurring chores: a repeater `SCHEDULED: <2027-01-04 Mon +1w>`.

### Bigger tasks (days, several steps)

Make a mini-project: a heading with sub-tasks or a checklist and a progress cookie.

```org
* TODO Write conference talk [1/4]                               :writing:
  DEADLINE: <2027-03-01 Mon>
** DONE Outline
** NEXT Draft slides
   SCHEDULED: <2027-01-18 Mon>
** TODO Rehearse with Carla                                      :@carla:
** TODO Submit
```

- Schedule only the `NEXT` step; the deadline sits on the parent and warns you 14 days ahead.
- Track time if useful: `<leader>oxi` when you start, `<leader>oxo` when you stop.
- Done: mark the parent `DONE`, later `<leader>o$`.

### Deciding what to do now

| Question | Answer |
|---|---|
| What's on today? | `<leader>od` (picker) or `<leader>oa` `a` (week agenda, `vd` = day view) |
| What's overdue / due soon? | the agenda's top lines (`Sched.Nx:`, `In N d.:`), or `<leader>o/` `d` in a file |
| What's important? | `<leader>oa` `m` → `PRIORITY="A"/!` |
| What fits in 15 minutes? | effort on the tasks, then in the agenda `_` `<` + a value (filter by effort) |

---

## 8. Workflow D: managing a team and the people in it

### 8.1 One place per person

In `team.org`, one level-1 heading per person, tagged with their person tag:

```org
* Anna Keller                                                    :@anna:
  :PROPERTIES:
  :ROLE:     Backend lead
  :START:    [2024-03-01]
  :END:
** 1:1 topics
*** TODO Ask about conference budget
*** TODO Feedback on the API review
** 1:1 notes
*** [2027-01-12 Tue] 1:1                                         :1on1:
    - wants more architecture work
    - [ ] me: check training budget
** Goals 2027
*** TODO Lead the DB migration                                   :goal:
** Feedback / observations
*** [2027-01-05 Tue] great incident handling                     :kudos:
```

- Because of tag inheritance, everything under `* Anna Keller` counts as `@anna`, so
  `<leader>oa` `m` → `+@anna` shows her 1:1 topics, goals, **and** her tasks in all project files.
- Collect topics during the week: a TODO heading under `** 1:1 topics` (or capture `t` and refile).
- In the 1:1: `<leader>of` → "Anna" → `<CR>`; go through `1:1 topics`, mark them DONE; write notes under
  a new dated heading (`<leader>ois`, `<leader>oi!`).
- After the 1:1: action items for Anna become `TODO` headings with `:@anna:` in the right project;
  your own become your TODOs.
- Private notes about people: keep them in this file; it's in the vault, which no AI client may read
  (your `kraxli_ai_ignore` / Claude deny rules).

### 8.2 Delegate a task and follow it up

1. Write or find the task, tag it with the person (`:@ben:`).
2. Set it to `WAITING` (`<C-c><C-t>` `w`): you're asked for a note ("Ben does it, due Friday"); the
   change is logged with a time.
3. Set a follow-up date: `<leader>os` → `fri` (the day you want to check). It then appears in your
   agenda that day. If it has a hard due date, also `<leader>oD`.
4. Follow up: when it comes back, mark it `DONE`; if not, `<leader>os` → `+3d` and add a note with
   `<C-c><C-z>`.

All you're waiting for: `<leader>oa` `T` → `WAITING`. Per person: `<leader>oa` `m` → `+@ben/WAITING`.

### 8.3 The team view

| Need | How |
|---|---|
| Everything one person has open | `<leader>oa` `m` → `+@anna/!` |
| What everyone's waiting on | `<leader>oa` `T` → `WAITING`, then `\` and a person key to filter |
| Workload per person | `<leader>oa` `m` → `+@anna/!`, then `<C-c><C-x><C-c>` (column view with Effort) |
| Who's on a team | `<leader>oa` `m` → `+#backend` |
| Team meeting agenda | a `team.org` heading `* Team meeting topics`, items with person tags |
| Several people at once | in an agenda view `/` → `+@anna+@ben` or `-@carla` |

### 8.4 Reviews and goals

- Goals as `TODO` headings tagged `:goal:` under each person, with a `DEADLINE` for the review date.
- Before a review: `<leader>oa` `m` → `+@anna+goal` and `+@anna+kudos` (all praise you noted), and
  `<leader>oa` `s` → `Anna` (full-text search in all files).

---

## 9. The daily and weekly routine

### Daily (10 minutes)

1. `<leader>oa` `a` (week agenda; `vd` = today only, `f` / `b` = next / previous period, `.` = today).
2. Work through today's entries in the agenda itself:

   | Agenda key | Action |
   |---|---|
   | `t` | change the TODO state |
   | `s` / `d` | schedule / set the deadline (e.g. `+1d` to move it to tomorrow) |
   | `<S-Right>` / `<S-Left>` | move the date one day later / earlier |
   | `,` / `+` / `-` | set / raise / lower the priority |
   | `:` | tags |
   | `e` | effort |
   | `z` | add a note |
   | `I` / `O` | clock in / out |
   | `R` | refile, `$` archive |
   | `<Tab>` / `<CR>` | open the entry in another window / in this window |
   | `<Space>` | show the entry without leaving the agenda |
   | `K` | capture a new entry |
   | `r` / `gr` | rebuild this view / all views |
   | `q` | quit |

3. Empty the inbox ([Workflow A](#5-workflow-a-capture-and-process-the-inbox)).

### Weekly review (30–60 minutes)

1. **Inbox**: empty it.
2. **Waiting**: `<leader>oa` `T` → `WAITING`. Chase what's overdue, `z` for a note.
3. **Projects**: `<leader>oa` `m` → `+project/!`. Each project: does every subproject have a `NEXT`?
   Milestones in time? (`<leader>oa` `#` lists stuck projects once configured.)
4. **People**: open `team.org`, prepare the 1:1 topics.
5. **Next week**: `<leader>oa` `a`, `f` for next week; reschedule what doesn't fit.
6. **Clean up**: archive finished tasks and projects (`<leader>o$`). In the agenda: mark entries with
   `m`, then `B` `$` archives all marked at once.
7. **Time** (optional): `<leader>oxr` in a review file for a clock table of the week.

---

## 10. Finding things: every search at a glance

### Pickers (fuzzy, jump to the choice)

| Key | Shows |
|---|---|
| `<leader>of` | headings of **all** org files (title, TODO state, tags, file) |
| `<leader>oF` | headings of the current file (in org files) |
| `<leader>od` | today's agenda entries |
| `<leader>oN` | open TODOs of all files |
| `<leader>oG` | pick a tag, then a heading with it |
| `<leader>og` | go to a heading in the agenda files (refile-style prompt) |

### Agenda views (`<leader>oa`, then)

| Key | View | Example input |
|---|---|---|
| `a` | week agenda | — |
| `t` | all open TODOs | — |
| `T` | TODOs with one keyword | `WAITING`, `NEXT` |
| `m` | tag / property match | `+@anna/!`, `+project-someday`, `PRIORITY="A"`, `Effort<1` |
| `M` | like `m`, TODOs only | `+#backend` |
| `s` | full-text search | `invoice`, `+postgres -mysql`, `*` at the start = headings only |
| `S` | like `s`, TODOs only | `budget` |
| `n` | agenda + all TODOs | — |
| `#` | stuck projects | needs `stuck_projects` (section 11) |
| `/` | regexp in all files, to quickfix | `TODO.*Anna` |
| `<` | restrict to the current file / subtree first | then any view |

Match syntax (`m`, `M`): `+a-b` = tag a and not b, `a|b` = a or b, `/!` = only not-done,
`/NEXT|WAITING` = these keywords, `PROP="value"`, `DEADLINE<="<+7d>"` = due within a week,
`LEVEL=2`. The same from the command line: `:Org agenda m +@anna/!`, `:Org tags_search`, `:Org search`.

### Inside one file

| Key | Shows |
|---|---|
| `<leader>o/` | sparse tree: fold the file to the matches. `t` TODOs, `m` match, `/` regexp, `d` due deadlines, `C` clear |
| `<C-c>\` | sparse tree for a tag match |
| `<leader>o.`, `gO` | headings of this file |

### Inside an agenda view (filters, no rebuild)

`/` combined filter (`+@anna-#frontend`), `\` one tag, `<` this category (project file), `_` effort,
`=` regexp, `^` this top heading, `|` remove all filters.

---

## 11. Optional settings (not active yet)

These go into the org plugin file's `opts` (`lua/plugins/org.lua` in LazyVim,
`lua/plugins/kraxli/org-nvim.lua` in AstroNvim). Ask Claude to add any of them to both configs.

Already active (2026-12-26): the TODO states of [3.2](#32-todo-states), `*.org`-only agenda files with the
archives in the text search, and refiling into all files (`refile.max_level = 3`).

```lua
-- 1. ask for a note when a task becomes WAITING or CANCELLED (and log when WAITING ends)
todo_keywords = { "TODO(t) | DONE(d)", "NEXT(n) WAITING(w@/!) | CANCELLED(c@)" },

-- 2. state changes, notes and clock lines in a folded :LOGBOOK: drawer instead of the body
log_into_drawer = true,

-- 3. a parent can't be DONE while children are open; :ORDERED: t forces the order of siblings
enforce_todo_dependencies = true,

-- 4. tags for people and teams with keys, in every file (instead of #+TAGS lines)
tags = { "@anna(a)", "@ben(b)", "@carla(c)", "#backend", "#frontend", "project", "meeting" },

agenda = {
  -- 5. stuck projects (<leader>oa #): headings tagged project without a TODO/NEXT/WAITING below
  stuck_projects = { match = "+project/-DONE", todo_keywords = { "NEXT", "TODO", "WAITING" } },
  -- 6. your own views in the <leader>oa menu
  custom_commands = {
    w = { description = "Weekly review", types = {
      { type = "agenda", span = "week" },
      { type = "todo", match = "WAITING", header = "Waiting for" },
      { type = "stuck", header = "Stuck projects" },
    } },
    p = { description = "Projects", type = "tags_todo", match = "+project/!" },
    d = { description = "Delegated by person", type = "tags_todo", match = "/WAITING" },
  },
},

-- 7. more capture templates (add to capture.templates next to t; targets are relative to <vault>/org)
-- m = { description = "Meeting", template = "* %^{Title} :meeting:\n  %U\n  - attendees: %?",
--       target = "meetings.org", datetree = true },
-- w = { description = "Delegated", template = "* WAITING %? :%^{Who|@anna|@ben|@carla}:\n  SCHEDULED: %^t\n  CREATED: %U" },
-- o = { description = "1:1 topic", template = "* TODO %?", target = "team.org", headline = "1:1 topics" },
```

---

## 12. Command and key reference

### Global (anywhere)

| Key | Action |
|---|---|
| `<leader>oa`, `<C-c>a` | agenda menu |
| `<leader>oc`, `<C-c>c` | capture (`t` = task) |
| `<leader>oo` | open `gtd-actions.org` |
| `<leader>of` / `od` / `oN` / `oG` | pickers (section 10) |
| `<leader>og` | go to a heading |
| `<leader>ols`, `<C-c>l` | store a link |
| `<leader>oxj` / `oxo` / `oxq` | clocked task: jump / clock out / cancel |

### In the capture window

`<C-c><C-c>` or `<leader>ow` save, `<C-c><C-k>` or `<leader>ok` abort, `<C-c><C-w>` or `<leader>or` save
and refile.

### Commands

| Command | Does |
|---|---|
| `:Org` | picker of every org action |
| `:Org agenda [key] [args]` | an agenda view, e.g. `:Org agenda m +@anna/!` |
| `:Org capture [key]` | capture with a template |
| `:Org search {text}`, `:Org tags_search {match}`, `:Org todo_list [KW]` | searches |
| `:Org occur {regexp}`, `:Org tags_sparse_tree {match}` | sparse trees in the current file |
| `:Org refile_goto`, `:Org refile_goto_last` | jump to a refile target / to the last refile |
| `:Org clock_in_last` | clock in the last task again |
| `:Org export` | export (HTML, PDF, Markdown, …) |
| `:Org align_tags` | realign all tags of the file |
| `:Org tutor` | interactive tutorial |
| `:OrgActions` | open `gtd-actions.org` |

`g?` in an org file or agenda lists every key of that buffer; `:h org` is the full manual.
