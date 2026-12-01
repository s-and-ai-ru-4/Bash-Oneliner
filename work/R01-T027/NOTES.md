# R01-T027 - Readline case commands

## Objective
Explore Bash Readline case conversion shortcuts and custom bindings.

## Interactive experiments

- Esc + u: hello became HELLO.
- Esc + l: HELLO became hello.
- Esc + c: hello became Hello.

The cursor was moved to the beginning of the word before conversion.

## Alt versus Esc

Alt acts as the Meta key in compatible terminals.
Pressing Esc followed by the letter is an alternative.

## Custom binding

The test.inputrc file binds Ctrl+x followed by u
to the upcase-word function.

The custom shortcut converted custom to CUSTOM.

## Emacs and Vi modes

The default case conversion shortcuts were available
in Emacs mode.

After running set -o vi, bind -P reported that
the three case conversion functions were unbound
in the active keymap.

## Automated verification

The original checker encountered exit code 139.
Using script to provide a pseudo-terminal resolved
the interactive Bash execution problem.

## Evidence

readline.log contains the interactive terminal recording.
test.inputrc contains the custom binding.
check.sh verifies the default and custom bindings.

## Conclusion

Readline shortcuts improve command-line editing.
Custom bindings can be tested without modifying
the user's permanent inputrc configuration.

## Test environment

Linux 6.8.0-1070-azure x86_64
GNU bash, version 5.2.21(1)-release (x86_64-pc-linux-gnu)

## Automated results

upcase-word can be found on "\C-xu", "\eu".
PASS: Custom uppercase binding
upcase-word can be found on "\C-xu", "\eu".
PASS: Default uppercase binding
downcase-word can be found on "\el".
PASS: Default lowercase binding
capitalize-word can be found on "\ec".
PASS: Default capitalize binding
All 4 checks passed
