# AnteREPL human QA/QC session

Run from an updated checkout:

```sh
perl -Ilib script/anterepl
```

Enter each line separately unless instructed to paste a block. Answer confirmation
questions separately. Use Ctrl-End to return to fresh input after editing an older
screen row. Record the first unexpected result, exact input, and terminal dimensions.

At startup, expect a white border enclosing VRAM and a single command legend line
below it. In an 80x24 terminal the interior is 78x21. The cursor should be a
blinking bar; Insert changes it to a blinking block, and Insert again restores
the bar. The input loop controls blinking; cursor shape depends on terminal support. Legend labels
are commands to type and submit with Enter, not Ctrl-key bindings.

## 1. Screen editing and output replacement

```text
E s triple return 3 * shift
say triple 14
say "keep this line below"
```

Expect 42 and the keeper line. Move up, change 14 to 13, and press Enter.
Expect 39 to replace 42 directly below the edited command, without an extra blank
line; the later command remains. Typing inserts by default. At the start of a
row, Left moves to the previous row's end; the top row is the boundary.

Before moving on, return to fresh input and use the exact conference regression:

```text
E s square return shift ** 2
say square 7
```

Expect 49 without a compiler warning. The shorthand inserts `shift()` for the
simple numeric power only; literal Perl still needs the parentheses.

## 2. Uppercase commands and HELP

```text
cls
H
```

Expect `REPL commands must be uppercase; try, "CLS".` and no raw bareword error.
H displays complete HELP with screenful pauses. Stop the listing with lowercase
`q`; this listing key does not quit the REPL.

## 3. Implicit words and real quotes

```text
$count = 2
a one, two, threee
D \@a
colors red, q{dark blue}, qq{value:$count}, qw(green white)
D \@colors
E ar names Ada, Bob
E h options color => blue, count => 3
E hr record name => Ada, tags => [one, two]
D $names
D \%options
D $record
P $record
```

Expect exact spellings, including `threee`; colors contains `red`, `dark blue`,
`value:2`, `green`, `white`. D shows the expected structures; P shows Devel::Peek
internals. These values are absent from LIST.

## 4. Multiline immediate code

Type this block, editing a middle line with the cursor before closing the brace:

```text
EVAL do {
    $runs++;
    say "block $runs";
}
```

Expect `block 1` once the block is submitted. LIST remains empty. Repeat with a
bracketed paste: it waits for Enter. Ctrl-N inserts a newline without submitting;
Shift-Enter should do likewise if the terminal sends a distinct key sequence.

## 5. Ordinary Perl remains available

```text
$_ = "red"
EVAL s /red/blue/
say $_
E sub ar ($) { say $_[0] }
EVAL ar "ordinary call"
say join q{:}, qw(one two)
E sub twice ($) { 2 * $_[0] }
say twice 21
```

Expect `blue`, `ordinary call`, `one:two`, and 42. EVAL evaluates literal Perl;
E reserves the five shorthand tags. No persistent mode change is needed.
Each line above must submit with one Enter. In particular, `($)` is a complete
prototype: the definition is silent, and the following call runs separately.
`EVAL s/red/blue/` also works without the space after `s`.

Enter `CLS`; it must clear the display. Then `say twice 21` must still print 42.
If an entry unexpectedly keeps collecting lines, Ctrl-C cancels it while
keeping the REPL open. Ctrl-D outside AUTO exits when the stored program is saved.

With an empty program, try these lines:

~~~text
10 use strict;
20 use warnings;
30 use v5.10;
40 sub func1 { say "hi!" }
L, 30-30
RUN
func1()
EVAL use v5.10; say "one evaluation";
say $^V
NEW!
~~~

Expect the version declaration at line 30, then `hi!` and `one evaluation`.
The last `say` displays the Perl version running AnteREPL.

## 6. Redefinition and cancellation


Enter `E s triple return 4 * shift`. At `[y/N]`, press Enter.
`say triple 14` must still print 42. Repeat the definition and answer `y`;
expect the usual redefinition warning, and then 56.

```text
E! s triple return 3 * shift
say triple 14
E a colors (die "must not run")
```

The forced definition does not ask, still warns, and restores 42. Decline the
colors replacement: the expression must not run and colors must remain intact.
Then try `colors! green, blue`; it replaces colors without asking.

`E a bad red-blue` must give a friendly ambiguity explanation. Retry as
`E a bad "red-blue"`; D should show the literal string.

## 7. AUTO, numbering, and aligned LIST

```text
A 5 5
say "first"
say "second"
E a live one, two
```

Press Ctrl-D to end AUTO, then:

```text
L
R
D \@live
```

Expect only these stored lines, with code starting in the same column:

```text
5  say "first";
10 say "second";
```

RUN prints first and second; live contains one and two. AUTO does not echo a
second numbered copy by default. Start A again, then Ctrl-C: AUTO ends and exit
instructions appear; the REPL stays open. AAAA also ends AUTO.

## 8. Delete, undo, ranges, and forced actions

Enter `DD 5`. Test cancellation with Enter, `n`, Ctrl-D, Esc, and Ctrl-C,
reissuing the command each time. After each cancellation, L must retain both
lines. Then issue DD again and answer `y`: line 5 disappears.

```text
U!
L 5-10
DD! 5
U!
RR 20 20
```

Forced deletion and undo do not ask. Decline RR: numbers stay 5 and 10.
`RR! 20 20` changes them to 20 and 40; `U!` restores 5 and 10.

For a long LIST, start `A 15 5` and paste enough complete `say "scroll";` lines
to exceed the terminal height. End AUTO and try L, LLL, and
LLLL: listing scrolls; slow/pause modes respond to their displayed controls. Use
`DD! 15-` afterward to remove the extra lines, retaining 5 and 10.

## 9. SAVE, LOAD, and the local editor

Use a fresh temporary directory:

```text
use File::Temp qw(tempdir)
$qa_dir = tempdir(CLEANUP => 1)
chdir $qa_dir
S session.pl
10 say "changed"
S session.pl
```

Decline the overwrite; the file still contains the earlier first/second program.
`S! session.pl` writes the changed program without asking.

EE opens the program in EDITOR. Change a line, save, and close the editor; decline
the REPL confirmation and verify L still shows the original source. Repeat with
EE!; the editor's changes apply without another question. EE numbers edited
source 10,20,... . Test `LL session.pl`: No preserves current source; Yes reloads.
`LL! session.pl` reloads without asking. Saved files contain source, not session
functions, variables, or screen text.

## 10. Environment values and snapshots

Use the test-only name ANTE_REPL_QA:

```text
V1 ANTE_REPL_QA old
V4 vars.env
V1 ANTE_REPL_QA new
```

Decline the replacement; `V ANTE_REPL_QA` still shows old. Then:

```text
V1! ANTE_REPL_QA new
V6
```

Decline reload; the value remains new. V6! restores old from the snapshot.
V2 asks before removal; No retains it, while `V2! ANTE_REPL_QA` removes it.
V3 opens VAR=value text in EDITOR; edit one test value and verify declining the
prepared replacement leaves the live environment unchanged.

## 11. Screen clearing, resizing, and workspace reset

C asks before clearing; decline and check the screen remains usable. C! clears
the interior and resize bank; the border and legend remain. Cursor movement
must never enter either. L still shows the program, and `say triple 14` is 42.

Shrink the terminal: expect a crop warning with the full terminal dimensions
needed for recovery. The frame and legend must still fit. Enlarge it: lost text must not return
automatically. RRRR asks before recovery; No retains the active screen. RRRR! restores
the saved screen when the terminal is large enough. This never changes source
or executes displayed text. A later C! discards the recovery copy.

RRR asks before discarding live variables/functions. No preserves triple. RRR!
resets the workspace without asking; F is empty while L retains the program.

## 12. Exit and plain mode

Q always asks, even with saved source. No keeps the session. Q! exits without
asking, restores the terminal and cursor style, and prints this exact farewell
on its own line: `Thank you, i hope something good happens to you today!`

Restart with:

```sh
perl -Ilib script/anterepl --plain
```

There should be no frame or legend in plain mode. Enter Q: expect the
confirmation question, not a Perl bareword error. Answer n, then Q!: expect
the farewell and exit. Restart and repeat a small definition, numbered line,
and deletion cancellation. Also check QUIT, QUIT!, and Ctrl-D with saved source:
each interactive exit prints the farewell once.
Screen movement and Esc cancellation are screen-mode checks. Enter, No, Ctrl-D,
and Ctrl-C should still cancel destructive questions in plain mode.

Piped input is covered by automated tests: it cannot confirm, never consumes the
next command as an answer, and requires explicit `!` for destructive shortcuts.
Batch output has no farewell.

Automated baseline: 1,112 tests in 13 files; 24 terminal check groups passed.

## Games and RUN/STOP

Start in an empty directory with an 80 × 24 terminal. Enter
`LOAD breakout.bperl` and `RUN`. Move with the arrows and launch with
Space. Press Ctrl-C and enter `DUMP $ball`. Enter `CONT` and verify the
same game resumes. Shrink the window until the resize message appears.
Enlarge it, check that the game waits for Enter, then resume. Press Esc,
edit the listing and enter `RUN` to start a new game.

Load `rail-gunner.bperl` and start it with Enter. Test movement and tap
Space once to start firing and once to stop. Try each mode using M on
the title screen. Press Ctrl-C during a rail shot, inspect `$ship`, and
verify `RRRRR` resumes the round. Save a copy to a new local filename.
