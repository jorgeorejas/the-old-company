const fengari = require('fengari');
const {lua, lauxlib, lualib, to_luastring} = fengari;
const L = lauxlib.luaL_newstate();
lualib.luaL_openlibs(L);
const file = process.argv[2];
if (lauxlib.luaL_dofile(L, to_luastring(file)) !== 0) {
  console.error("ERROR:", lua.lua_tojsstring(L, -1)); process.exit(1);
}
