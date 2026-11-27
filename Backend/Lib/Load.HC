#help_index "Games/Backend"
//Backend runtime, compile order.  Games do:   #include "::/Home/Backend/Lib/Load"   (a second include is harmless)
#ifndef BK_LIB_LOADED
#define BK_LIB_LOADED 1
Cd(__DIR__);;
#include "Host"
#include "Gfx"
#include "View3"
#endif
#help_index ""
