/*
** test_base0/capi_test.c -- C API checks for the base-0 flavour.
**
** The same file is compiled twice: once against this repository's lua55.lib
** and once against a stock Lua 5.3.4.  Every "check" must pass on base-0 and
** (the whole point) fail on stock Lua; the "invariant" ones are expected to
** pass on both and document the parts that deliberately keep 1-based
** behaviour.
**
** Output format (one line per item):
**   ok    <description>
**   FAIL  <description>
**   INV   <description>        (invariant, expected to pass on both)
**
** Exit status: 0 when no check failed.
*/

#include <stdio.h>
#include <string.h>
#include <stdlib.h>

#include "lua.h"
#include "lauxlib.h"
#include "lualib.h"

static int nchecks, nfail, ninvariant, ninvariant_fail;

static void report (const char *status, const char *what)
{
  printf("%-5s %s\n", status, what);
}

static void check (int cond, const char *what)
{
  nchecks++;
  if (!cond) { nfail++; report("FAIL", what); }
  else report("ok", what);
}

static void invariant (int cond, const char *what)
{
  ninvariant++;
  if (!cond) { ninvariant_fail++; report("FAIL", what); }
  else report("INV", what);
}

/* ------------------------------------------------------------------------- */
/* helpers                                                                   */
/* ------------------------------------------------------------------------- */

/* report the type of the upvalue numbered 0 */
static int first_upvalue_type (lua_State *L)
{
  lua_pushvalue(L, lua_upvalueindex(0));
  lua_pushstring(L, lua_typename(L, lua_type(L, -1)));
  return 1;
}

/* report the type of the upvalue numbered 1 */
static int second_upvalue_type (lua_State *L)
{
  lua_pushvalue(L, lua_upvalueindex(1));
  lua_pushstring(L, lua_typename(L, lua_type(L, -1)));
  return 1;
}

/* compile and run a helper chunk, leaving its single result on the stack */
static void run_chunk (lua_State *L, const char *chunk)
{
  if (luaL_loadstring(L, chunk) != LUA_OK) {
    fprintf(stderr, "cannot compile helper chunk: %s\n", lua_tostring(L, -1));
    exit(2);
  }
  if (lua_pcall(L, 0, 1, 0) != LUA_OK) {
    fprintf(stderr, "error in helper chunk: %s\n", lua_tostring(L, -1));
    exit(2);
  }
}

/* ------------------------------------------------------------------------- */
/* table indexing                                                            */
/* ------------------------------------------------------------------------- */

static void test_table_indexing (lua_State *L)
{
  int i;

  /* a table filled with lua_rawseti at 0, 1, 2 */
  lua_newtable(L);
  for (i = 0; i < 3; i++) {
    lua_pushinteger(L, i * 10);
    lua_rawseti(L, -2, i);
  }
  check(lua_rawlen(L, -1) == 3,
        "lua_rawlen of a table filled at 0,1,2 is 3");
  invariant(lua_rawgeti(L, -1, 0) == LUA_TNUMBER,
            "lua_rawgeti(t, 0) finds the explicitly stored key 0");
  invariant(lua_tointeger(L, -1) == 0, "t[0] == 0");
  lua_pop(L, 1);
  invariant(lua_rawgeti(L, -1, 3) == LUA_TNIL, "t[3] is nil");
  lua_pop(L, 1);

  /* luaL_len follows the length operator */
  lua_pushstring(L, "zero");
  lua_seti(L, -2, 0);
  invariant(lua_geti(L, -1, 0) == LUA_TSTRING, "lua_geti(t, 0) finds it");
  lua_pop(L, 1);
  check(luaL_len(L, -1) == 3, "luaL_len(t) == #t == 3");
  lua_pop(L, 1);   /* the table */

  /* a Lua-side constructor */
  run_chunk(L, "return {10, 20, 30}");
  invariant(lua_rawlen(L, -1) == 3, "constructor {10,20,30}: rawlen == 3");
  check(lua_rawgeti(L, -1, 0) == LUA_TNUMBER, "constructor: t[0] exists");
  check(lua_tointeger(L, -1) == 10, "constructor: t[0] == 10");
  lua_pop(L, 1);
  invariant(lua_rawgeti(L, -1, 1) == LUA_TNUMBER, "constructor: t[1] exists");
  check(lua_tointeger(L, -1) == 20, "constructor: t[1] == 20");
  lua_pop(L, 1);
  check(lua_rawgeti(L, -1, 3) == LUA_TNIL, "constructor: t[3] is nil");
  lua_pop(L, 1);

  /* lua_next starts at key 0 */
  lua_pushnil(L);
  check(lua_next(L, -2) != 0, "lua_next yields an element");
  check(lua_type(L, -2) == LUA_TNUMBER, "the first key is a number");
  check(lua_tointeger(L, -2) == 0, "the first key is 0");
  lua_pop(L, 2);   /* value and key */
  lua_pop(L, 1);   /* the table */
}

/* ------------------------------------------------------------------------- */
/* registry                                                                  */
/* ------------------------------------------------------------------------- */

static void test_registry_indices (lua_State *L)
{
  check(LUA_RIDX_MAINTHREAD == 0, "LUA_RIDX_MAINTHREAD == 0");
  check(LUA_RIDX_GLOBALS == 1, "LUA_RIDX_GLOBALS == 1");
  check(LUA_RIDX_LAST == 2, "LUA_RIDX_LAST == 2 (the number of reserved slots)");

  /* look the slots up by their *literal* index, not through the macros */
  check(lua_rawgeti(L, LUA_REGISTRYINDEX, 0) == LUA_TTHREAD,
        "registry[0] is the main thread");
  lua_pop(L, 1);
  check(lua_rawgeti(L, LUA_REGISTRYINDEX, 1) == LUA_TTABLE,
        "registry[1] is the globals table");
  if (lua_type(L, -1) == LUA_TTABLE) {
    lua_pushglobaltable(L);
    check(lua_rawequal(L, -1, -2), "registry[1] is exactly _G");
    lua_pop(L, 1);
  }
  lua_pop(L, 1);
}

/* ------------------------------------------------------------------------- */
/* references                                                                */
/* ------------------------------------------------------------------------- */

static void test_references (lua_State *L)
{
  int r0, r1, t;

  lua_newtable(L);
  t = lua_gettop(L);

  lua_pushstring(L, "first");
  r0 = luaL_ref(L, t);
  check(r0 == 0, "luaL_ref: the first reference is 0");

  lua_pushstring(L, "second");
  r1 = luaL_ref(L, t);
  check(r1 == 1, "luaL_ref: the second reference is 1");

  /* the reference table holds exactly the two references: in stock Lua the
  ** free-list header at index 1 is an extra element, so this is a base-0
  ** check, not an invariant */
  check(luaL_len(L, t) == 2, "the reference table has length 2");

  /* free the first one and take it again: it must come back as 0 */
  luaL_unref(L, t, r0);
  lua_pushstring(L, "reused");
  check(luaL_ref(L, t) == 0, "luaL_ref: the freed reference 0 is reused");

  invariant(LUA_REFNIL < 0 && LUA_NOREF < 0 && LUA_NOREF != LUA_REFNIL,
            "LUA_REFNIL / LUA_NOREF are distinct negative sentinels");
  invariant(LUA_REFNIL != 0, "LUA_REFNIL is not 0 (0 is a reference now)");

  /* 'nil' has a fixed reference in both flavours, but its value differs */
  lua_pushnil(L);
  check(luaL_ref(L, t) == LUA_REFNIL, "luaL_ref(nil) returns LUA_REFNIL");

  lua_pop(L, 1);   /* the reference table */
}

/* ------------------------------------------------------------------------- */
/* upvalues                                                                  */
/* ------------------------------------------------------------------------- */

static void test_upvalues (lua_State *L)
{
  const char *name;

  /* a Lua closure with two upvalues */
  run_chunk(L, "local a = 7; local b = 'bee'; "
               "return function() return a, b end");

  name = lua_getupvalue(L, -1, 0);
  check(name != NULL, "lua_getupvalue(f, 0) exists");
  if (name != NULL) {
    check(strcmp(name, "a") == 0, "upvalue 0 is named 'a'");
    check(lua_tointeger(L, -1) == 7, "upvalue 0 has the value 7");
    lua_pop(L, 1);
  }

  name = lua_getupvalue(L, -1, 1);
  check(name != NULL, "lua_getupvalue(f, 1) exists");
  if (name != NULL) {
    check(strcmp(name, "b") == 0, "upvalue 1 is named 'b'");
    check(lua_type(L, -1) == LUA_TSTRING, "upvalue 1 has a string value");
    lua_pop(L, 1);
  }

  /* lua_setupvalue at 0 replaces the first upvalue */
  lua_pushinteger(L, 99);
  name = lua_setupvalue(L, -2, 0);
  if (name != NULL) {
    check(strcmp(name, "a") == 0, "lua_setupvalue(f, 0) sets 'a'");
  }
  else {
    check(0, "lua_setupvalue(f, 0) sets 'a'");
    lua_pop(L, 1);   /* the value was not consumed */
  }
  lua_pop(L, 1);     /* the closure */

  /* the pseudo-index spelling must agree with the API numbering */
  lua_pushinteger(L, 42);        /* upvalue 0 */
  lua_pushstring(L, "str");      /* upvalue 1 */
  lua_pushcclosure(L, first_upvalue_type, 2);
  check(lua_pcall(L, 0, 1, 0) == LUA_OK, "calling the probe closure works");
  check(strcmp(lua_tostring(L, -1), "number") == 0,
        "lua_upvalueindex(0) is the first upvalue");
  lua_pop(L, 1);

  lua_pushinteger(L, 42);
  lua_pushstring(L, "str");
  lua_pushcclosure(L, second_upvalue_type, 2);
  lua_pcall(L, 0, 1, 0);
  check(strcmp(lua_tostring(L, -1), "string") == 0,
        "lua_upvalueindex(1) is the second upvalue");
  lua_pop(L, 1);
}

/* ------------------------------------------------------------------------- */
/* locals                                                                    */
/* ------------------------------------------------------------------------- */

static void test_locals (lua_State *L)
{
  const char *name;

  /* the function at the top of the stack, inspected by index.
  ** note: with ar == NULL, lua_getlocal() does NOT push the value. */
  run_chunk(L, "return function(alpha, beta) return alpha end");

  name = lua_getlocal(L, NULL, 0);
  check(name != NULL, "lua_getlocal(f, 0) finds a local");
  if (name != NULL)
    check(strcmp(name, "alpha") == 0,
          "local 0 is the first parameter 'alpha'");

  name = lua_getlocal(L, NULL, 1);
  check(name != NULL, "lua_getlocal(f, 1) finds a local");
  if (name != NULL)
    check(strcmp(name, "beta") == 0,
          "local 1 is the second parameter 'beta'");

  check(lua_getlocal(L, NULL, 2) == NULL, "local 2 does not exist");
  lua_pop(L, 1);   /* the function */
}

/* ------------------------------------------------------------------------- */
/* things that deliberately keep their 1-based behaviour                     */
/* ------------------------------------------------------------------------- */

static void test_stack_is_unchanged (lua_State *L)
{
  int base = lua_gettop(L);

  lua_pushinteger(L, 111);
  lua_pushinteger(L, 222);
  invariant(lua_gettop(L) == base + 2,
            "lua_gettop still counts stack slots (1-based)");
  invariant(lua_tointeger(L, base + 1) == 111,
            "stack index 'base + 1' is the first pushed value");
  invariant(lua_tointeger(L, -2) == 111,
            "negative stack indices are unchanged");
  invariant(lua_absindex(L, -1) == base + 2, "lua_absindex is unchanged");
  lua_pop(L, 2);
}

static void test_error_positions (lua_State *L)
{
  const char *msg;
  int base = lua_gettop(L);
  int status;

  /* runtime error on line 3 of the chunk -> 1-based line number 3.
  ** (The load result is checked before the call, so that a failed load
  ** cannot leave junk on the stack for the following checks.) */
  status = luaL_loadstring(L, "local x = 1\nlocal y = 2\nerror('boom')\n");
  invariant(status == LUA_OK, "the erroring chunk loads");
  if (status == LUA_OK) {
    invariant(lua_pcall(L, 0, 0, 0) != LUA_OK, "the erroring chunk fails");
    msg = lua_tostring(L, -1);
    invariant(msg != NULL && strstr(msg, ":3:") != NULL,
              "runtime errors report a 1-based line number (3)");
  }
  lua_settop(L, base);

  /* syntax error on line 1 */
  invariant(luaL_loadstring(L, "local x = = 1") != LUA_OK,
            "bad chunk does not load");
  msg = lua_tostring(L, -1);
  invariant(msg != NULL && strstr(msg, ":1:") != NULL,
            "syntax errors report a 1-based line number (1)");
  lua_settop(L, base);
}

/* ------------------------------------------------------------------------- */

int main (void)
{
  lua_State *L = luaL_newstate();
  if (L == NULL) {
    fprintf(stderr, "cannot create a Lua state\n");
    return 2;
  }
  luaL_openlibs(L);

  /* Each group starts from an empty stack: a failing check may leave extra
  ** values behind (stock Lua takes different paths), and the following
  ** groups must not inherit that. */
  lua_settop(L, 0);  test_table_indexing(L);
  lua_settop(L, 0);  test_registry_indices(L);
  lua_settop(L, 0);  test_references(L);
  lua_settop(L, 0);  test_upvalues(L);
  lua_settop(L, 0);  test_locals(L);
  lua_settop(L, 0);  test_stack_is_unchanged(L);
  lua_settop(L, 0);  test_error_positions(L);
  lua_settop(L, 0);

  lua_close(L);

  printf("\n=== C API: %d check(s), %d failure(s) "
         "(plus %d invariant check(s), %d failure(s))\n",
         nchecks, nfail, ninvariant, ninvariant_fail);
  if (ninvariant_fail > 0) {
    printf("=== invariant checks must pass on stock Lua as well\n");
    return 1;
  }
  return nfail == 0 ? 0 : 1;
}

