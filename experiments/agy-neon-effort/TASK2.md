You are in an empty working directory. Write a single file `sheet.mjs` (Node.js ESM, no dependencies) that exports `createSheet()`. It returns an object with `set(ref, raw)` and `get(ref)`. Follow this spec exactly; hidden tests check every rule.

**Cells.** A reference is one letter A–Z followed by a row 1–99, case-insensitive (`a1` = `A1`). `get` on a ref outside that range returns `"#REF"`; `set` on one is ignored. A cell that was never set, or was set to `""`, is empty: `get` returns `0`.

**Raw values.** If `raw` does not start with `=`: when `raw.trim()` is non-empty and `Number(raw.trim())` is finite, the cell holds that number; otherwise it holds the string `raw` unchanged. If it starts with `=`, the rest is a formula. `get` always reflects the latest `set` of every cell.

**Formula grammar**, from lowest to highest precedence:
1. Comparison `=`, `<>`, `<`, `>`, `<=`, `>=` (non-associative: at most one per level; `1<2<3` is `#PARSE`). Result is `1` or `0`.
2. `+` and `-`, left-associative.
3. `*` and `/`, left-associative.
4. `^`, right-associative (`2^3^2` = 512).
5. Unary `-` and `+` bind tighter than `^`: `-2^2` = 4, `2^-1` = 0.5.
6. Atoms: decimal numbers (`3`, `0.5`, `.5`), cell refs, parenthesised expressions, function calls `NAME(arg, ...)` (name case-insensitive). Whitespace is allowed between tokens. A range `A1:B3` (rectangle, either corner order) is allowed only as a direct function argument; anywhere else it is `#PARSE`.

**Functions.** `SUM`, `MIN`, `MAX`, `AVG` take one or more arguments, each an expression or range. Inside these four, a cell reached through a range or a bare ref argument that is empty or holds a string is skipped (not counted). Other expression arguments must be numbers. `SUM` of nothing counted is 0; `MIN`/`MAX` of nothing counted is 0; `AVG` of nothing counted is `#DIV/0`. `IF(cond, a, b)` takes exactly three arguments, evaluates `cond`, then evaluates only the chosen branch (non-zero number → `a`); a string `cond` is `#VALUE`. Wrong argument count for `IF`, or zero arguments for the others, is `#PARSE`. Unknown function name is `#NAME`.

**Values in expressions.** A referenced empty cell is `0`. A referenced string cell used in arithmetic or as `cond` is `#VALUE`. A formula may evaluate to a string only when it is exactly a single ref to a string cell (`=A1`); that string is the result. Comparisons: two numbers compare numerically; two strings compare case-insensitively for `=`/`<>` only (other string comparisons are `#VALUE`); string vs number is `#VALUE`.

**Errors** are the strings `#PARSE`, `#REF`, `#NAME`, `#VALUE`, `#DIV/0`, `#CYCLE`. Division by zero is `#DIV/0`. A ref to a row 0 or above 99 inside a formula is `#REF` (a ref like `A100`; tokens like `AA1` are `#PARSE`). Parse errors win over everything: a formula that does not parse is `#PARSE` even if it would also reference a bad cell. Otherwise evaluation is left to right and the first error met is the result (so `=1/0+A100` is `#DIV/0`, `=A100+1/0` is `#REF`); an error in a referenced cell propagates, including inside ranges, except that `IF` never evaluates the branch it does not take. A cell that is part of a reference cycle is `#CYCLE`; a cell that depends on a cycle cell (and meets it before any other error) also gets `#CYCLE`. `IF` laziness applies to cycles too: a cycle only exists through branches actually evaluated.

When done, reply with one line: DONE. Do not leave files in this directory other than `sheet.mjs`; you may test however you like.
