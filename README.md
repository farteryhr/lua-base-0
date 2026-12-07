# lua-base-0

A patch of Lua 5.3.4 where *array indices start at 0*, keeping the diff against
the official distribution as small as possible (no new syntax, no new standard
functions, no removed features).

The upstream source distribution is kept as-is at the root of the repository;
all the changes are plain C edits marked with `base 0 mod` comments. Branch
names follow the upstream release they are based on (`5.3.4`, and later
`5.5.1`).

```lua
local t = {10, 20, 30}   -- t[0] == 10, t[1] == 20, t[2] == 30
print(#t)                -- 3   (number of elements, one past the last index)
t[#t] = 40               -- append
for i, v in ipairs(t) do print(i, v) end   -- 0,10  1,20  2,30  3,40
print(string.sub('abcdef', 0, 3))          -- "abc"   (half-open range [0,3))
print(table.concat({1, 2, 3}, '-'))        -- "1-2-3"
```

## What changed

### Tables

* The array part is `[0, n)`. A table constructor `{a, b, c}` stores `a, b, c`
  at `t[0], t[1], t[2]`, and `next`/`pairs`/`ipairs` visit those keys.
* `#t` is the *number of elements*: `t[0 .. #t-1]` are non-nil and `t[#t]` is
  nil. Consequently `t[#t] = v` appends, `t[#t - 1]` is the last element and
  "one past the end" is `#t`.
* `ipairs` yields `0, 1, 2, ...`. (Its internal control value starts at `-1`,
  which is only visible if you call the iterator yourself.)

### Numeric `for`

Unchanged: both limits are **inclusive**, as in stock Lua.

```lua
for i = 0, 3 do ... end      -- 0, 1, 2, 3
for i = 3, 0, -1 do ... end  -- 3, 2, 1, 0
```

### Strings

Positions are 0-based and ranges are **half-open**, `[i, j)`:

| function | meaning |
| --- | --- |
| `string.sub(s, i, j)` | bytes `i` up to but not including `j`; `string.sub(s, 0, 3) == "abc"` for `"abcdef"` |
| `string.byte(s, i, j)` | bytes of `[i, j)`; `string.byte(s)` is byte 0 |
| `string.find` / `string.match` | return the start and the **one past the end** offset of the match |
| `string.gmatch` | returns captures; `()` position captures are 0-based; `%0`, `%1`, ... keep their original meaning |
| `string.unpack(fmt, s, pos)` | `pos` is 0-based; the next position is returned 0-based |

Negative indices count back from the end (`-1` is the last character), and a
too-negative index is clamped to the beginning, as in stock Lua.

### `table` library

All positions are 0-based; ranges are half-open:

* `table.insert(t, [pos,] v)` — `pos` in `[0, #t]`.
* `table.remove(t [, pos])` — `pos` in `[0, #t]`; the `#t` border case (stock
  Lua's `#t + 1`) is kept: it removes nothing and returns nil.
* `table.concat(t, sep, i, j)` — concatenates `[i, j)`.
* `table.move(a, f, e, t [, b])` — moves `[f, e)`.
* `table.pack(...)` — `t.n` is the number of arguments, values in `[0, n)`.
* `table.unpack(t, i, e)` — unpacks `[i, e)`; the defaults are `0` and `#t`.
* `table.sort(t)` — sorts `t[0 .. #t-1]`.

### `utf8` library

* `utf8.len(s, i, j)` — characters starting in `[i, j)`; defaults `0` and `#s`.
* `utf8.codepoint(s, i, j)` — codepoints of the characters starting in
  `[i, j)`; the default range is the single character at `i`.
* `utf8.codes(s)` — yields 0-based **byte** positions.
* `utf8.offset(s, n [, i])` — `n` counts characters starting *from* the one at
  `i`: `n = 0` is the character already at `i` (no movement), `n = 1` is the
  next one, and so on; negative `n` counts backwards from the end of the
  string. In other words the argument is a "how many characters to skip"
  count, not an absolute position.
* `utf8.len` reports the 0-based position of a malformed byte.

### `os` library

`os.date("*t")` and `os.time{...}` use 0-based `month` (0..11), `wday` (0..6,
Sunday is 0) and `yday` (0..365). `day`, `hour`, `min` and `sec` are unchanged.

### `math.random`

Kept pragmatic, and unchanged by this port: `math.random(n)` returns
`[0, n)`, `math.random(a, b)` returns the closed range `[a, b]`,
`math.random()` returns `[0, 1)`.

### `debug` library

* `debug.getlocal(level, n)` / `debug.setlocal(level, n, v)` — locals are
  numbered from 0 (so 0 is the first parameter).
* `debug.getupvalue` / `debug.setupvalue` / `debug.upvalueid` /
  `debug.upvaluejoin` — upvalues are numbered from 0.
* Varargs are still addressed by negative numbers (`-1` is the first vararg),
  because 0 is now a valid local index.

### C API

* `lua_getupvalue`, `lua_setupvalue`, `lua_upvalueid`, `lua_upvaluejoin` take
  0-based upvalue numbers, and `lua_upvalueindex(0)` is the first upvalue, so
  the two spellings agree.
* `luaL_ref`/`luaL_unref` hand out references starting at 0;
  `LUA_REFNIL` is `-2` and `LUA_NOREF` is `-3`.
* The registry slots are `LUA_RIDX_MAINTHREAD == 0`, `LUA_RIDX_GLOBALS == 1`,
  `LUA_RIDX_LAST == 2`.
* Everything else that takes a table index (`lua_geti`, `lua_seti`,
  `lua_rawgeti`, `lua_rawseti`, `lua_rawlen`, `luaL_len`, ...) simply follows
  the new table layout.

## What did *not* change (on purpose)

* **Line and column numbers** in error messages, `debug.getinfo` and
  tracebacks stay 1-based, because that is what every other language and every
  editor expects.
* **C API stack indices** (`lua_gettop`, `lua_settop`, `lua_rotate`,
  `lua_insert`, `luaL_checkinteger(L, 1)`, ...) stay 1-based: they address the
  argument stack, not an array. As a consequence, error messages still say
  "bad argument #1" for the first argument.
* **Pattern captures** `%0`, `%1`, ... are unchanged.
* **The `arg` table** of the standalone interpreter keeps its layout: `arg[0]`
  is the script name and the script arguments start at `arg[1]`. Because the
  length operator now counts `arg[0]` as well, `#arg` is one larger than the
  number of script arguments.
* **Counting** functions: `select('#', ...)`, `table.pack(...).n`,
  `string.rep(s, n)`, the replacement count of `string.gsub`, the number of
  `n` in `os.date`-style values, and so on, are counts and therefore stay
  as they were.
* `math.random(n)`'s half-open range (see above) is a deliberate exception to
  the "ranges are half-open only where they are index ranges" rule, chosen for
  practicality.
* `debug.getlocal`'s vararg indices (see above) are a deliberate exception.

## Building (Windows, MSVC)

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\build.ps1
```

This uses the locally installed VS2017 build tools and writes `lua.exe`,
`luac.exe` and `lua53.lib` into `.\build`. Any POSIX-ish environment can keep
using the stock `Makefile`.

## Tests

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\run_tests.ps1
```

`test_base0/` contains Lua-level tests plus a C API test. Every test case is
written so that it *passes on this flavour and fails on stock Lua 5.3.4*, which
is what makes the suite meaningful: it is run against both interpreters and the
stock run is expected to fail. A run where the stock interpreter passes
everything means the suite stopped testing anything.

`AGENTS.md` (working notes, not part of the distribution) is deliberately not
tracked by git.

## Status

* Base: Lua 5.3.4 (`lua-5.3.4` source distribution, unmodified file layout).
* Branch: `5.3.4`.
* Porting to a newer official release (5.5.x) is planned on its own branch.
