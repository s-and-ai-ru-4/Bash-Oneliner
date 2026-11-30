# Grep AND: order matters

Fixture: fixture.txt contains A then B, B then A, only A, only B, and AB.

grep 'A.*B' returns A then B and AB; it misses B then A because the regular expression requires A to precede B. Each of these order-independent forms returns exactly A then B, B then A, and AB:

- grep 'A' file | grep 'B'
- awk '/A/ && /B/' file
- grep -P '^(?=.*A)(?=.*B)' file (requires PCRE-enabled grep)

The README now recommends the portable two-grep pipeline and names the ordering limitation.
