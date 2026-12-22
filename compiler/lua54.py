"""Use the Lua 5.4 runtime directly, without running any target-specific code."""
import ctypes as c
from ctypes.util import find_library
import os

def run(code):
    lib=c.CDLL(os.environ.get("LUA54") or find_library("lua5.4") or "liblua5.4.so.0")
    ptr=c.c_void_p
    def function(name, result, *args):
        f=getattr(lib,name)
        f.restype=result
        f.argtypes=list(args)
        return f
    state=function("luaL_newstate",ptr)()
    if not state:
        raise MemoryError("luaL_newstate")
    try:
        function("luaL_openlibs",None,ptr)(state)
        load=function("luaL_loadstring",c.c_int,ptr,c.c_char_p)
        call=function("lua_pcallk",c.c_int,ptr,c.c_int,c.c_int,c.c_int,c.c_ssize_t,ptr)
        if load(state,code.encode()) or call(state,0,0,0,0,None):
            raise RuntimeError(function("lua_tolstring",c.c_char_p,ptr,c.c_int,ptr)(state,-1,None).decode())
    finally:
        function("lua_close",None,ptr)(state)
