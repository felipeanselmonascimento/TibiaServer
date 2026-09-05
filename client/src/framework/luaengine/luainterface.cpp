/*
 * Copyright (c) 2010-2026 OTClient <https://github.com/edubart/otclient>
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to deal
 * in the Software without restriction, including without limitation the rights
 * to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 * copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in
 * all copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 * OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
 * THE SOFTWARE.
 */

#include "luainterface.h"
#include "luaobject.h"

#ifdef __EMSCRIPTEN__
#include <bitlib/lbitlib.c>
#endif

#include <framework/core/resourcemanager.h>

LuaInterface g_lua;

void LuaInterface::init()
{
    createLuaState();

    // store global environment reference
    pushThread();
    getEnv();
    m_globalEnv = ref();
    pop();

    // check if demangle_class is working as expected
    assert(stdext::demangle_class<LuaObject>() == "LuaObject");

    // register LuaObject, the base of all other objects
    registerClass<LuaObject>();
    bindClassMemberFunction<LuaObject>("getClassName", &LuaObject::getClassName);

    registerClassMemberFunction<LuaObject>("getFieldsTable", [](LuaInterface*) -> int {
        const auto& obj = g_lua.popObject();
        obj->luaGetFieldsTable();
        return 1;
    });
}

void LuaInterface::terminate()
{
    // close lua state, it will release all objects
    closeLuaState();
    assert(m_totalFuncRefs == 0);
    assert(m_totalObjRefs == 0);
}

void LuaInterface::registerSingletonClass(const std::string_view className)
{
    newTable();
    pushValue();
    setGlobal(className);
    pop();
}

void LuaInterface::registerClass(const std::string_view className, const std::string_view baseClass)
{
    const std::string __className = className.data();

    // creates the class table (that it's also the class methods table)
    newTable();
    pushValue();
    setGlobal(className);
    const int klass = getTop();

    pushString(className);
    setField("__name", klass);

    pushString(baseClass);
    setField("__baseName", klass);

    // creates the class fieldmethods table
    newTable();
    pushValue();
    setGlobal(__className + "_fieldmethods"s);
    const int klass_fieldmethods = getTop();

    pushString(className);
    setField("__name", klass_fieldmethods);

    pushString(baseClass);
    setField("__baseName", klass_fieldmethods);

    // creates the class metatable
    newTable();
    pushValue();
    setGlobal(__className + "_mt"s);
    const int klass_mt = getTop();

    pushString(className);
    setField("__name", klass_mt);

    pushString(baseClass);
    setField("__baseName", klass_mt);

    // set metatable metamethods
    pushCppFunction(&LuaInterface::luaObjectGetEvent);
    setField("__index", klass_mt);
    pushCppFunction(&LuaInterface::luaObjectSetEvent);
    setField("__newindex", klass_mt);
    pushCppFunction(&LuaInterface::luaObjectEqualEvent);
    setField("__eq", klass_mt);
    pushCppFunction(&LuaInterface::luaObjectCollectEvent);
    setField("__gc", klass_mt);

    // set some fields that will be used later in metatable
    pushValue(klass);
    setField("methods", klass_mt);
    pushValue(klass_fieldmethods);
    setField("fieldmethods", klass_mt);

    // redirect methods and fieldmethods to the base class ones
    if (!className.empty() && className != "LuaObject") {
        // the following code is what create classes hierarchy for lua, by reproducing:
        // DerivedClass = { __index = BaseClass }
        // DerivedClass_fieldmethods = { __index = BaseClass_methods }

        // redirect the class methods to the base methods
        pushValue(klass);
        newTable();
        getGlobal(baseClass);
        setField("__index");
        setMetatable();
        pop();

        // redirect the class fieldmethods to the base fieldmethods
        pushValue(klass_fieldmethods);
        newTable();
        getGlobal(baseClass.data() + "_fieldmethods"s);
        setField("__index");
        setMetatable();
        pop();
    }

    // pops klass, klass_mt, klass_fieldmethods
    pop(3);
}

void LuaInterface::registerClassStaticFunction(const std::string_view className,
                                               const std::string_view functionName,
                                               const LuaCppFunction& function)
{
    registerClassMemberFunction(className, functionName, function);
}

void LuaInterface::registerClassMemberFunction(const std::string_view className,
                                               const std::string_view functionName,
                                               const LuaCppFunction& function)
{
    getGlobal(className);
    pushCppFunction(function);
    setField(functionName);
    pop();
}

void LuaInterface::registerClassMemberField(const std::string_view className,
                                            const std::string_view field,
                                            const LuaCppFunction& getFunction,
                                            const LuaCppFunction& setFunction)
{
    getGlobal(className.data() + "_fieldmethods"s);

    if (getFunction) {
        pushCppFunction(getFunction);
        setField(fmt::format("get_{}", field));
    }

    if (setFunction) {
        pushCppFunction(setFunction);
        setField(fmt::format("set_{}", field));
    }

    pop();
}

void LuaInterface::registerGlobalFunction(const std::string_view functionName, const LuaCppFunction& function)
{
    pushCppFunction(function);
    setGlobal(functionName);
}

int LuaInterface::luaObjectGetEvent(LuaInterface* lua)
{
    // stack: obj, key
    const auto& obj = lua->toObject(-2);
    const auto& key = lua->toString(-1);
    assert(obj);

    lua->remove(-1); // removes key

    // if a get method for this key exists, calls it
    lua->getMetatable(); // pushes obj metatable
    lua->getField("fieldmethods"); // push obj fieldmethods
    lua->remove(-2); // removes obj metatable
    lua->getField("get_" + key); // pushes get method
    lua->remove(-2); // remove obj fieldmethods
    if (!lua->isNil()) { // is the get method not nil?
        lua->insert(-2); // moves obj to the top
        lua->signalCall(1, 1); // calls get method, arguments: obj
        return 1;
    }
    lua->pop(); // pops the nil get method

    // if the field for this key exists, returns it
    obj->luaGetField(key);
    if (!lua->isNil()) {
        lua->remove(-2); // removes the obj
        // field value is on the stack
        return 1;
    }
    lua->pop(); // pops the nil field

    // pushes the method assigned by this key
    lua->getMetatable();  // pushes obj metatable
    lua->getField("methods"); // push obj methods
    lua->remove(-2); // removes obj metatable
    lua->getField(key); // pushes obj method
    lua->remove(-2); // remove obj methods
    lua->remove(-2); // removes obj

    // the result value is on the stack
    return 1;
}

int LuaInterface::luaObjectSetEvent(LuaInterface* lua)
{
    // stack: obj, key, value
    const auto& obj = lua->toObject(-3);
    const auto& key = lua->toString(-2);
    assert(obj);

    lua->remove(-2); // removes key
    lua->insert(-2); // moves obj to the top

    // check if a set method for this field exists and call it
    lua->getMetatable(); // pushes obj metatable
    lua->getField("fieldmethods"); // push obj fieldmethods
    lua->remove(-2); // removes obj metatable
    lua->getField("set_" + key); // pushes set method
    lua->remove(-2); // remove obj fieldmethods
    if (!lua->isNil()) { // is the set method not nil?
        lua->insert(-3); // moves func to -3
        lua->insert(-2); // moves obj to -2, and value to -1
        lua->signalCall(2, 0); // calls set method, arguments: obj, value
        return 0;
    }
    lua->pop(); // pops the nil set method

    // no set method exists, then treats as an field and set it
    lua->pop(); // pops the object
    obj->luaSetField(key); // sets the obj field
    return 0;
}

int LuaInterface::luaObjectEqualEvent(LuaInterface* lua)
{
    // stack: obj1, obj2
    bool ret = false;

    // check if obj1 == obj2
    if (lua->isUserdata(-1) && lua->isUserdata(-2)) {
        const auto* const objPtr2 = static_cast<LuaObjectPtr*>(lua->popUserdata());
        const auto* const objPtr1 = static_cast<LuaObjectPtr*>(lua->popUserdata());
        assert(objPtr1 && objPtr2);
        if (*objPtr1 == *objPtr2)
            ret = true;
    } else
        lua->pop(2);

    lua->pushBoolean(ret);
    return 1;
}

int LuaInterface::luaObjectCollectEvent(LuaInterface* lua)
{
    // gets object pointer
    auto* const objPtr = static_cast<LuaObjectPtr*>(lua->popUserdata());
    assert(objPtr);

    // resets pointer to decrease object use count
    objPtr->reset();
    --g_lua.m_totalObjRefs;
    return 0;
}

///////////////////////////////////////////////////////////////////////////////

bool LuaInterface::safeRunScript(const std::string& fileName)
{
    try {
        runScript(fileName);
        return true;
    } catch (stdext::exception& e) {
        g_logger.error("Failed to load script '{}': {}", fileName, e.what());
        return false;
    }
}

void LuaInterface::runScript(const std::string& fileName)
{
    loadScript(fileName);
    safeCall(0, 0);
}

void LuaInterface::runBuffer(const std::string_view buffer, const std::string_view source)
{
    loadBuffer(buffer, source);
    safeCall(0, 0);
}

void LuaInterface::loadScript(const std::string& fileName)
{
    // resolve file full path
    std::string filePath{ fileName.data() };
    if (!fileName.starts_with("/"))
        filePath = getCurrentSourcePath() + "/" + filePath;

    filePath = g_resources.guessFilePath(filePath, "lua");

    const auto& buffer = g_resources.readFileContents(filePath);
    const auto& source = "@" + filePath;
    loadBuffer(buffer, source);
}

void LuaInterface::loadFunction(const std::string_view buffer, const std::string_view source)
{
    if (buffer.empty()) {
        pushNil();
        return;
    }

    std::string buf;
    if (buffer.starts_with("function"))
        buf = fmt::format("__func = {}", buffer);
    else
        buf = fmt::format("__func = function(self)\n{}\nend", buffer);

    loadBuffer(buf, source);
    safeCall();

    // get the function
    getGlobal("__func");

    // reset the global __func
    pushNil();
    setGlobal("__func");
}

void LuaInterface::evaluateExpression(const std::string_view expression, const std::string_view source)
{
    // evaluates the expression
    if (!expression.empty()) {
        const auto& buffer = fmt::format("__exp = ({})", expression);
        loadBuffer(buffer, source);
        safeCall();

        // gets the expression result
        getGlobal("__exp");

        // resets global __exp
        pushNil();
        setGlobal("__exp");
    } else
        pushNil();
}

std::string LuaInterface::traceback(const std::string_view errorMessage, const int level)
{
    // gets debug.traceback
    getGlobal("debug");
    getField("traceback");
    remove(-2); // remove debug

    // calls debug.traceback(errorMessage, level)
    pushString(errorMessage);
    pushInteger(level);
    call(2, 1);

    // returns the traceback message
    return popString();
}

void LuaInterface::throwError(const std::string_view message)
{
    if (isInCppCallback()) {
        pushString(message);
        error();
    } else
        throw stdext::exception(message);
}

std::string LuaInterface::getCurrentSourcePath(int level)
{
    std::string path;
    if (!L)
        return path;

    if (g_luaThreadId > -1 && g_luaThreadId != stdext::getThreadId()) {
        g_logger.warning("GetCurrentSourcePath is being called outside the context of the lua call.");
        return path;
    }

    // check all stack functions for script source path
    while (true) {
        getStackFunction(level); // pushes stack function

        // only lua functions is wanted, because only them have a working directory
        if (isLuaFunction()) {
            path = functionSourcePath();
            break;
        }
        if (isNil()) {
            pop();
            break;
        }
        pop();

        // next level
        ++level;
    }

    return path;
}

int LuaInterface::safeCall(const int numArgs, const int numRets)
{
    assert(hasIndex(-numArgs - 1));

    // saves the current stack size for calculating the number of results later
    const int previousStackSize = stackSize();

    // pushes error function
    const int errorFuncIndex = previousStackSize - numArgs;
    pushCFunction(&LuaInterface::luaErrorHandler);
    insert(errorFuncIndex);

    // calls the function in protected mode (means errors will be caught)
    const int ret = pcall(numArgs, LUA_MULTRET, errorFuncIndex);

    remove(errorFuncIndex); // remove error func

    // if there was an error throw an exception
    if (ret != 0) {
        const std::string& error = popString();
        g_logger.error("Lua exception: {}", error);
        throw LuaException(error);
    }

    int rets = (stackSize() + numArgs + 1) - previousStackSize;
    while (numRets != -1 && rets != numRets) {
        if (rets < numRets) {
            pushNil();
            ++rets;
        } else {
            pop();
            --rets;
        }
    }

    // returns the number of results
    return rets;
}

int LuaInterface::signalCall(const int numArgs, const int numRets)
{
    int rets = 0;
    const int funcIndex = -numArgs - 1;

    try {
        // must be a function
        if (isFunction(funcIndex)) {
            rets = safeCall(numArgs);

            if (numRets != -1) {
                if (rets != numRets)
                    throw LuaException("function call didn't return the expected number of results", 0);
            }
        }
        // can also calls table of functions
        else if (isTable(funcIndex)) {
            // Coleta as funcoes ANTES de chamar qualquer uma. Chamando de dentro do
            // next(), UM handler que estourasse abortava a lista inteira e calava
            // todos os conectados depois dele -- em onGameStart sao 53, e o erro de
            // um modulo deixava metade dos outros sem inicializar, sem sintoma alem
            // da linha do handler que quebrou (foi assim que a barra de experiencia
            // do topbar nascia invisivel). Agora cada um erra por conta propria.
            std::vector<int> funcRefs;
            pushNil();
            while (next(funcIndex - 1)) {
                if (!isFunction()) {
                    g_logger.error("Protected lua call failed: attempt to call a non function");
                    pop();
                    continue;
                }

                funcRefs.emplace_back(ref()); // ref() popa o valor e deixa a chave no topo
            }

            bool done = false;
            for (const int funcRef : funcRefs) {
                if (!done) {
                    getRef(funcRef);

                    // repush arguments (o indice fixo caminha pelos argumentos)
                    for (int i = 0; i < numArgs; ++i)
                        pushValue(-numArgs - 1);

                    try {
                        rets = safeCall(numArgs);
                        if (rets == 1)
                            done = popBoolean();
                        else if (rets != 0)
                            pop(rets);
                    } catch (const stdext::exception& e) {
                        g_logger.error("Protected lua call failed: {}", e.what());
                    }
                }

                unref(funcRef);
            }

            // pops the table of function and arguments
            //
            // CLAMPADO de proposito. O construtor do `LuaException` chama
            // `g_lua.clearStack()`, que zera a pilha INTEIRA -- inclusive a tabela e os
            // argumentos que este laco ainda espera encontrar aqui. Um `pop(numArgs + 1)`
            // cego depois disso faz `lua_settop` com valor NEGATIVO: o topo passa a
            // apontar abaixo da base e o proximo `lua_newuserdata` escreve fora da pilha.
            // O sintoma nao aparece aqui, e sim no PACOTE SEGUINTE, com uma pilha de
            // chamada que nao menciona nada disto -- foi o crash do "yes" no Guide Luke.
            //
            // So' acontece nesta perna (tabela de handlers): quando o sinal tem UM
            // handler so', a perna do `isFunction` nao desempilha nada depois do erro.
            // Medido: 10 erros num handler unico -> sobrevive; 2 handlers sem erro ->
            // sobrevive; 2 handlers com um errando -> morre.
            pop(std::min<int>(numArgs + 1, stackSize()));

            if (numRets == 1 || numRets == -1) {
                rets = 1;
                pushBoolean(done);
            }
        }
        // nil values are ignored
        else if (isNil(funcIndex)) {
            pop(numArgs + 1); // pops the function and arguments
        }
        // if not nil, warn
        else {
            throw LuaException("attempt to call a non function value", 0);
        }
    } catch (stdext::exception& e) {
        g_logger.error("Protected lua call failed: {}", e.what());
    }

    // pushes nil values if needed
    while (numRets != -1 && rets < numRets) {
        pushNil();
        ++rets;
    }

    // returns the number of results on the stack
    return rets;
}

int LuaInterface::newSandboxEnv()
{
    newTable(); // pushes the new environment table
    newTable(); // pushes the new environment metatable
    getRef(getGlobalEnvironment());  // pushes the global environment
    setField("__index"); // sets metatable __index to the global environment
    setMetatable(); // assigns environment metatable
    return ref(); // return a reference to the environment table
}

///////////////////////////////////////////////////////////////////////////////
// lua C functions

int LuaInterface::luaScriptLoader(lua_State* L)
{
    ScopedState scopedState(g_lua, L);

    // loads the script as a function
    const auto& fileName = g_lua.popString();

    try {
        g_lua.loadScript(fileName);
        return 1;
    } catch (stdext::exception& e) {
        g_lua.pushString("\n\t"s + e.what());
        return 1;
    }
}

int LuaInterface::lua_dofile(lua_State* L)
{
    ScopedState scopedState(g_lua, L);
    const auto& file = g_lua.popString();

    try {
        g_lua.loadScript(file);
        g_lua.call(0, LUA_MULTRET);
        return g_lua.stackSize();
    } catch (stdext::exception& e) {
        g_lua.pushString(e.what());
        scopedState.restore();
        return lua_error(L);
    }
}

int LuaInterface::lua_dofiles(lua_State* L)
{
    ScopedState scopedState(g_lua, L);

    std::string contains;
    if (g_lua.getTop() > 2) {
        contains = g_lua.popString();
    }

    bool recursive = false;
    if (g_lua.getTop() > 1) {
        recursive = g_lua.popBoolean();
    }

    const auto& directory = g_lua.popString();
    g_lua.loadFiles(directory, recursive, contains);

    return 0;
}

int LuaInterface::lua_loadfile(lua_State* L)
{
    ScopedState scopedState(g_lua, L);
    const auto& fileName = g_lua.popString();

    try {
        g_lua.loadScript(fileName);
        return 1;
    } catch (stdext::exception& e) {
        g_lua.pushNil();
        g_lua.pushString(e.what());
        scopedState.restore();
        return lua_error(L);
    }
}

int LuaInterface::luaErrorHandler(lua_State* L)
{
    ScopedState scopedState(g_lua, L);

    // pops the error message
    auto error = g_lua.popString();

    // prevents repeated tracebacks
    if (error.find("stack traceback:") == std::string::npos)
        error = g_lua.traceback(error, 1);

    // pushes the new error message with traceback information
    g_lua.pushString(error);
    return 1;
}

int LuaInterface::luaCppFunctionCallback(lua_State* L)
{
    ScopedState scopedState(g_lua, L);

    // retrieves function pointer from userdata
    const auto* const funcPtr = static_cast<LuaCppFunctionPtr*>(g_lua.popUpvalueUserdata());
    assert(funcPtr);

    int numRets = 0;

    // do the call
    try {
        ++g_lua.m_cppCallbackDepth;
        numRets = (*(funcPtr->get()))(&g_lua);
        --g_lua.m_cppCallbackDepth;
        assert(numRets == g_lua.stackSize());
    } catch (stdext::exception& e) {
        --g_lua.m_cppCallbackDepth;
        // cleanup stack
        while (g_lua.stackSize() > 0)
            g_lua.pop();
        numRets = 0;
        g_lua.pushString(fmt::format("C++ call failed: {}", g_lua.traceback(e.what())));
        scopedState.restore();
        return lua_error(L);
    } catch (const std::exception& e) {
        --g_lua.m_cppCallbackDepth;
        while (g_lua.stackSize() > 0)
            g_lua.pop();
        numRets = 0;
        g_lua.pushString(fmt::format("C++ std::exception: {}", g_lua.traceback(e.what())));
        scopedState.restore();
        return lua_error(L);
    } catch (...) {
        --g_lua.m_cppCallbackDepth;
        while (g_lua.stackSize() > 0)
            g_lua.pop();
        numRets = 0;
        g_lua.pushString(g_lua.traceback("Unknown C++ exception"));
        scopedState.restore();
        return lua_error(L);
    }

    return numRets;
}

int LuaInterface::luaCollectCppFunction(lua_State* L)
{
    ScopedState scopedState(g_lua, L);

    auto* const funcPtr = static_cast<LuaCppFunctionPtr*>(g_lua.popUserdata());
    assert(funcPtr);
    funcPtr->reset();
    --g_lua.m_totalFuncRefs;
    return 0;
}

void LuaInterface::registerTable(lua_State* L_STATE, const std::string& tableName)
{
    // _G[tableName] = {}
    lua_newtable(L_STATE);
    lua_setglobal(L_STATE, tableName.c_str());
}

void LuaInterface::registerMethod(lua_State* L_STATE, const std::string& globalName, const std::string& methodName, const lua_CFunction func)
{
    // globalName.methodName = func
    lua_getglobal(L_STATE, globalName.c_str());
    lua_pushcfunction(L_STATE, func);
    lua_setfield(L_STATE, -2, methodName.c_str());

    // pop globalName
    lua_pop(L_STATE, 1);
}

#ifndef LUAJIT_VERSION
///////////////////////////////////////////////////////////////////////////////
// from here all next functions are interfaces for the Lua API
int LuaInterface::luaBitNot(lua_State* L_STATE)
{
    int32_t number = static_cast<int64_t>(lua_tonumber(L_STATE, -1));
    lua_pushnumber(L_STATE, ~number);
    return 1;
}

int LuaInterface::luaBitAnd(lua_State* L_STATE)
{
    int n = lua_gettop(L_STATE); \
        uint32_t number = static_cast<uint32_t>(lua_tonumber(L_STATE, -1));
    for (int i = 1; i < n; ++i)
        number &= static_cast<uint32_t>(lua_tonumber(L_STATE, i));
    lua_pushnumber(L_STATE, number);
    return 1;
}

int LuaInterface::luaBitOr(lua_State* L_STATE)
{
    int n = lua_gettop(L_STATE); \
        uint32_t number = static_cast<uint32_t>(lua_tonumber(L_STATE, -1));
    for (int i = 1; i < n; ++i)
        number |= static_cast<uint32_t>(lua_tonumber(L_STATE, i));
    lua_pushnumber(L_STATE, number);
    return 1;
}

int LuaInterface::luaBitXor(lua_State* L_STATE)
{
    int n = lua_gettop(L_STATE); \
        uint32_t number = static_cast<uint32_t>(lua_tonumber(L_STATE, -1));
    for (int i = 1; i < n; ++i)
        number ^= static_cast<uint32_t>(lua_tonumber(L_STATE, i));
    lua_pushnumber(L_STATE, number);
    return 1;
}

int LuaInterface::luaBitLeftShift(lua_State* L_STATE)
{
    uint32_t n1 = static_cast<uint32_t>(lua_tonumber(L_STATE, 1));
    uint32_t n2 = static_cast<uint32_t>(lua_tonumber(L_STATE, 2));
    lua_pushnumber(L_STATE, (n1 << n2));
    return 1;
}

int LuaInterface::luaBitRightShift(lua_State* L_STATE)
{
    uint32_t n1 = static_cast<uint32_t>(lua_tonumber(L_STATE, 1));
    uint32_t n2 = static_cast<uint32_t>(lua_tonumber(L_STATE, 2));
    lua_pushnumber(L_STATE, (n1 >> n2));
    return 1;
}
#endif

void LuaInterface::createLuaState()
{
    // creates lua state
    L = luaL_newstate();
    if (!L)
        g_logger.fatal("Unable to create lua state");

    // load lua standard libraries
    luaL_openlibs(L);

#ifdef __EMSCRIPTEN__
    luaopen_bit(L);
#endif

#ifndef LUAJIT_VERSION
    // load Bit lib for bitwise operations
    registerTable(L, "Bit");
    registerMethod(L, "Bit", "bnot", LuaInterface::luaBitNot);
    registerMethod(L, "Bit", "band", LuaInterface::luaBitAnd);
    registerMethod(L, "Bit", "bor", LuaInterface::luaBitOr);
    registerMethod(L, "Bit", "bxor", LuaInterface::luaBitXor);
    registerMethod(L, "Bit", "lshift", LuaInterface::luaBitLeftShift);
    registerMethod(L, "Bit", "rshift", LuaInterface::luaBitRightShift);
#endif

    // creates weak table
    newTable();
    newTable();
    pushString("v");
    setField("__mode");
    setMetatable();
    m_weakTableRef = ref();

    // installs script loader
    getGlobal("package");
    getField("loaders");
    pushCFunction(&LuaInterface::luaScriptLoader);
    rawSeti(5);
    pop(2);

    // replace dofile
    pushCFunction(&LuaInterface::lua_dofile);
    setGlobal("dofile");

    // dofiles
    pushCFunction(&LuaInterface::lua_dofiles);
    setGlobal("dofiles");

    // replace loadfile
    pushCFunction(&LuaInterface::lua_loadfile);
    setGlobal("loadfile");
}

void LuaInterface::closeLuaState()
{
    if (L) {
        // close lua, it also collects
        lua_close(L);
        L = nullptr;
    }
}

void LuaInterface::collectGarbage() const
{
    // prevents recursive collects
    static bool collecting = false;
    if (!collecting) {
        collecting = true;

        // we must collect two times because __gc metamethod
        // is called on uservalues only the second time
        for (int i = -1; ++i < 2;)
            lua_gc(L, LUA_GCCOLLECT, 0);

        collecting = false;
    }
}

void LuaInterface::loadBuffer(const std::string_view buffer, const std::string_view source)
{
    // loads lua buffer
    // 266 dos nossos .lua comecam com BOM UTF-8; o LuaJIT ignora, o Lua 5.1 puro
    // (build de browser) nao — dava "unexpected symbol near 'ï'" no corelib.
    std::string_view code = buffer;
    if (code.size() >= 3 && static_cast<uint8_t>(code[0]) == 0xEF && static_cast<uint8_t>(code[1]) == 0xBB && static_cast<uint8_t>(code[2]) == 0xBF)
        code.remove_prefix(3);
    const int ret = luaL_loadbuffer(L, code.data(), code.length(), source.data());
    if (ret != 0)
        throw LuaException(popString(), 0);
}

int LuaInterface::pcall(const int numArgs, const int numRets, const int errorFuncIndex)
{
    assert(hasIndex(-numArgs - 1));
    return lua_pcall(L, numArgs, numRets, errorFuncIndex);
}

void LuaInterface::call(const int numArgs, const int numRets)
{
    assert(hasIndex(-numArgs - 1));
    lua_call(L, numArgs, numRets);
}

void LuaInterface::error()
{
    assert(hasIndex(-1));
    lua_error(L);
}

int LuaInterface::ref() const
{
    const int ref = luaL_ref(L, LUA_REGISTRYINDEX);
    assert(ref != LUA_NOREF);
    assert(ref < INT32_MAX);
    return ref;
}

int LuaInterface::weakRef()
{
    static int id = 0;

    // generates a new id
    if (++id == INT32_MAX)
        id = 0;

    // gets weak table
    getRef(m_weakTableRef);
    insert(-2);

    // sets weak_table[id] = v
    rawSeti(id);

    // pops weak table
    pop();

    return id;
}

void LuaInterface::unref(const int ref)
{
    if (ref < 0 || L == nullptr)
        return;

    // O unico chamador e' ~LuaObject, e destrutor roda onde a ultima referencia morre —
    // inclusive nas threads de render do g_asyncDispatcher, que soltam shared_ptr de
    // widget/thing. luaL_unref de la' escreve no registro e na lista do GC ao mesmo tempo
    // que a thread de lua aloca, e o dano so' estoura depois (crash em gc_sweep,
    // lua_newuserdata, lua_pushcclosure — sempre longe da causa). Adiar para a thread certa.
    if (g_luaThreadId > -1 && g_luaThreadId != stdext::getThreadId()) {
        std::scoped_lock lock(m_pendingUnrefMutex);
        m_pendingUnrefs.emplace_back(ref);
        return;
    }

    luaL_unref(L, LUA_REGISTRYINDEX, ref);
}

void LuaInterface::flushPendingUnrefs()
{
    if (L == nullptr)
        return;

    std::vector<int> refs;
    {
        std::scoped_lock lock(m_pendingUnrefMutex);
        if (m_pendingUnrefs.empty())
            return;

        refs.swap(m_pendingUnrefs);
    }

    for (const int ref : refs)
        luaL_unref(L, LUA_REGISTRYINDEX, ref);
}

const char* LuaInterface::typeName(const int index)
{
    assert(hasIndex(index));
    const int type = lua_type(L, index);
    return lua_typename(L, type);
}

std::string LuaInterface::functionSourcePath() const
{
    std::string path;

    // gets function source path
    lua_Debug ar;
    memset(&ar, 0, sizeof(ar));
    lua_getinfo(L, ">Sn", &ar);
    if (ar.source) {
        // scripts coming from files has source beginning with '@'
        if (ar.source[0] == '@') {
            path = ar.source;
            path = path.substr(1, path.find_last_of('/') - 1);
            path = path.substr(0, path.find_last_of(':'));
        }
    }

    return path;
}

void LuaInterface::insert(const int index)
{
    assert(hasIndex(index));
    lua_insert(L, index);
}

void LuaInterface::remove(const int index)
{
    assert(hasIndex(index));
    lua_remove(L, index);
}

bool LuaInterface::next(const int index)
{
    assert(hasIndex(index));
    return lua_next(L, index);
}

void LuaInterface::getStackFunction(const int level)
{
    lua_Debug ar;
    if (lua_getstack(L, level, &ar) == 1)
        lua_getinfo(L, "f", &ar);
    else
        pushNil();
}

void LuaInterface::getRef(const int ref) const
{
    lua_rawgeti(L, LUA_REGISTRYINDEX, ref);
}

void LuaInterface::getWeakRef(const int weakRef)
{
    // pushes weak_table[weakRef]
    getRef(m_weakTableRef);
    rawGeti(weakRef);
    remove(-2);
}

void LuaInterface::setGlobalEnvironment(const int env)
{
    pushThread();
    getRef(env);
    assert(isTable());
    setEnv();
    pop();
}

void LuaInterface::setMetatable(const int index)
{
    assert(hasIndex(index));
    lua_setmetatable(L, index);
}

void LuaInterface::getMetatable(const int index)
{
    assert(hasIndex(index));
    lua_getmetatable(L, index);
}

void LuaInterface::getField(const std::string_view key, const int index)
{
    assert(hasIndex(index));
    assert(isUserdata(index) || isTable(index));
    lua_getfield(L, index, key.data());
}

void LuaInterface::setField(const std::string_view key, const int index)
{
    assert(hasIndex(index));
    assert(isUserdata(index) || isTable(index));
    lua_setfield(L, index, key.data());
}

void LuaInterface::getEnv(int index)
{
    assert(hasIndex(index));
#ifdef LUAJIT_VERSION
    lua_getfenv(L, index);
#else
    lua_getupvalue(L, index, 1);
#endif
}

void LuaInterface::setEnv(int index)
{
    assert(hasIndex(index));
#ifdef LUAJIT_VERSION
    lua_setfenv(L, index);
#else
    const char* name = lua_setupvalue(L, index, 1);
    assert(strcmp(name, "_ENV") == 0);
#endif
}

void LuaInterface::getTable(const int index)
{
    assert(hasIndex(index));
    lua_gettable(L, index);
}

void LuaInterface::setTable(const int index)
{
    assert(hasIndex(index));
    lua_settable(L, index);
}

void LuaInterface::clearTable(const int index)
{
    assert(hasIndex(index) && isTable(index));

    pushNil(); // table, nil

    while (next(index - 1)) { // table, key, value
        pop(); // table, key
        pushValue(); // table, key, key
        if (next(index - 2)) { // table, key, nextkey, value
            pop(); // table, key, nextkey
            insert(-2); // table, nextkey, key
            pushNil(); // table, nextkey, key, nil
            rawSet(index - 3); // table, nextkey
        } else { // table, key
            pushNil(); // table, key, nil
            rawSet(index - 2); // table
            break;
        }
    }
}

void LuaInterface::getGlobal(const std::string_view key) const
{
    lua_getglobal(L, key.data());
}

void LuaInterface::getGlobalField(const std::string_view globalKey, const std::string_view fieldKey)
{
    getGlobal(globalKey);
    if (!isNil()) {
        assert(isTable() || isUserdata());
        getField(fieldKey);
        remove(-2);
    }
}

void LuaInterface::setGlobal(const std::string_view key)
{
    assert(hasIndex(-1));
    lua_setglobal(L, key.data());
}

void LuaInterface::rawGet(const int index)
{
    assert(hasIndex(index));
    lua_rawget(L, index);
}

void LuaInterface::rawGeti(const int n, const int index)
{
    assert(hasIndex(index));
    lua_rawgeti(L, index, n);
}

void LuaInterface::rawSet(const int index)
{
    assert(hasIndex(index));
    lua_rawset(L, index);
}

void LuaInterface::rawSeti(const int n, const int index)
{
    assert(hasIndex(index));
    lua_rawseti(L, index, n);
}

void LuaInterface::newTable() const
{
    lua_newtable(L);
}

void LuaInterface::createTable(const int narr, const int nrec) const
{
    lua_createtable(L, narr, nrec);
}

void* LuaInterface::newUserdata(const int size) const
{
    return lua_newuserdata(L, size);
}

void LuaInterface::pop(const int n)
{
    if (n > 0) {
        assert(hasIndex(-n));
        lua_pop(L, n);
    }
}

long LuaInterface::popInteger()
{
    assert(hasIndex(-1));
    const long v = toInteger(-1);
    pop();
    return v;
}

double LuaInterface::popNumber()
{
    assert(hasIndex(-1));
    const double v = toNumber(-1);
    pop();
    return v;
}

bool LuaInterface::popBoolean()
{
    assert(hasIndex(-1));
    const bool v = toBoolean(-1);
    pop();
    return v;
}

std::string LuaInterface::popString()
{
    assert(hasIndex(-1));
    std::string v = toString(-1);
    pop();
    return v;
}

void* LuaInterface::popUserdata()
{
    assert(hasIndex(-1));
    void* v = toUserdata(-1);
    pop();
    return v;
}

LuaObjectPtr LuaInterface::popObject()
{
    assert(hasIndex(-1));
    const auto& v = toObject(-1);
    pop();
    return v;
}

void* LuaInterface::popUpvalueUserdata() const
{
    return lua_touserdata(L, lua_upvalueindex(1));
}

void LuaInterface::checkStack(const int n) const
{
    // Isto era `assert(getTop() <= 20)` no cabecalho: um no-op em release (NDEBUG) e,
    // mesmo em debug, uma conferencia DEPOIS do push -- tarde demais. O Lua so' garante
    // LUA_MINSTACK (20) slots; empurrar alem disso sem reservar escreve FORA da pilha
    // alocada. O sintoma e' access violation dentro do proprio `lua_newuserdata`/
    // `lua_push*`, com uma pilha de chamada que nao diz nada sobre quem encheu a pilha:
    // foi assim que um erro de Lua num handler de pacote (o `addWidget` inexistente no
    // onAddAutomapFlag) derrubava o cliente no pacote SEGUINTE.
    if (!lua_checkstack(L, n))
        g_logger.fatal("Lua stack overflow: nao foi possivel reservar {} slot(s)", n);

    // Vazamento de slot nao e' mais fatal, mas continua sendo bug. Em operacao normal o
    // topo fica <= 20 (LUA_MINSTACK); qualquer coisa acima disso e' alguem que empurrou e
    // nao desempilhou. Limitado para nao virar enxurrada.
    static int avisos = 0;
    if (avisos < 15) {
        if (const int top = getTop(); top > 20) {
            ++avisos;
            g_logger.warning("[PILHA] topo do Lua em {} slots (esperado <= 20)", top);
        }
    }
}

void LuaInterface::pushNil()
{
    checkStack();
    lua_pushnil(L);
}

void LuaInterface::pushInteger(const int64_t v)
{
    checkStack();
    lua_pushinteger(L, v);
}

void LuaInterface::pushNumber(const double v)
{
    checkStack();
    lua_pushnumber(L, v);
}

void LuaInterface::pushBoolean(const bool v)
{
    checkStack();
    lua_pushboolean(L, v);
}

void LuaInterface::pushString(const std::string_view v)
{
    checkStack();
    lua_pushlstring(L, v.data(), v.length());
}

void LuaInterface::pushLightUserdata(void* p)
{
    checkStack();
    lua_pushlightuserdata(L, p);
}

void LuaInterface::pushThread()
{
    checkStack();
    lua_pushthread(L);
}

void LuaInterface::pushObject(const LuaObjectPtr& obj)
{
    // 2 slots: o userdata e a metatable que vem logo atras. Este era o push que NAO
    // reservava nada -- e e' exatamente onde o crash batia (`lua_newuserdata`)
    checkStack(2);

    // fills a new userdata with a new LuaObjectPtr pointer
    new(newUserdata(sizeof(LuaObjectPtr))) LuaObjectPtr(obj);
    ++m_totalObjRefs;

    obj->luaGetMetatable();
    if (isNil())
        g_logger.fatal("Metatable for class '{}' not found, did you bind the C++ class?", obj->getClassName());
    setMetatable();
}

void LuaInterface::pushCFunction(const LuaCFunction func, const int n)
{
    lua_pushcclosure(L, func, n);
    checkStack();
}

void LuaInterface::pushCppFunction(const LuaCppFunction& func)
{
    // create a pointer to func (this pointer will hold the function existence)
    new(newUserdata(sizeof(LuaCppFunctionPtr))) LuaCppFunctionPtr(new LuaCppFunction(func));
    ++m_totalFuncRefs;

    // sets the userdata __gc metamethod, needed to free the function pointer when it gets collected
    newTable();
    pushCFunction(&LuaInterface::luaCollectCppFunction);
    setField("__gc");
    setMetatable();

    // actually pushes a C function callback that will call the cpp function
    pushCFunction(&LuaInterface::luaCppFunctionCallback, 1);
}

void LuaInterface::pushValue(const int index)
{
    assert(hasIndex(index));
    lua_pushvalue(L, index);
    checkStack();
}

bool LuaInterface::isNil(const int index)
{
    assert(hasIndex(index));
    return lua_isnil(L, index);
}

bool LuaInterface::isBoolean(const int index)
{
    assert(hasIndex(index));
    return lua_isboolean(L, index);
}

bool LuaInterface::isNumber(const int index)
{
    assert(hasIndex(index));
    return lua_isnumber(L, index);
}

bool LuaInterface::isString(const int index)
{
    assert(hasIndex(index));
    return lua_isstring(L, index);
}

bool LuaInterface::isTable(const int index)
{
    assert(hasIndex(index));
    return lua_istable(L, index);
}

bool LuaInterface::isFunction(const int index)
{
    assert(hasIndex(index));
    return lua_isfunction(L, index);
}

bool LuaInterface::isCFunction(const int index)
{
    assert(hasIndex(index));
    return lua_iscfunction(L, index);
}

bool LuaInterface::isUserdata(const int index)
{
    assert(hasIndex(index));
    return lua_isuserdata(L, index);
}

bool LuaInterface::toBoolean(const int index)
{
    assert(hasIndex(index));
    return static_cast<bool>(lua_toboolean(L, index));
}

int LuaInterface::toInteger(const int index)
{
    assert(hasIndex(index));
    return lua_tointeger(L, index);
}

double LuaInterface::toNumber(const int index)
{
    assert(hasIndex(index));
    return lua_tonumber(L, index);
}

std::string_view LuaInterface::toVString(const int index)
{
    assert(hasIndex(index));
    const char* value = lua_tostring(L, index);
    return value != nullptr ? value : ""sv;
}

std::string LuaInterface::toString(const int index)
{
    assert(hasIndex(index));
    std::string str;
    size_t len;
    const char* data = lua_tolstring(L, index, &len);
    if (data && len > 0)
        str.assign(data, len);
    return str;
}

void* LuaInterface::toUserdata(const int index)
{
    assert(hasIndex(index));
    return lua_touserdata(L, index);
}

LuaObjectPtr LuaInterface::toObject(const int index)
{
    assert(hasIndex(index));
    if (isUserdata(index)) {
        auto* const objRef = static_cast<LuaObjectPtr*>(toUserdata(index));
        if (objRef && *objRef)
            return *objRef;
    }
    return nullptr;
}

int LuaInterface::getTop() const
{
    return lua_gettop(L);
}

std::string LuaInterface::getSource(const int level)
{
    lua_Debug ar;
    ar.short_src[0] = 0;
    ar.currentline = 0;
    if (lua_getstack(L, level, &ar) == 1) {
        lua_getinfo(L, "Sl", &ar);
    }
    return std::string(ar.short_src) + ":" + std::to_string(ar.currentline);
}

void LuaInterface::loadFiles(const std::string& directory, const bool recursive, const std::string& contains)
{
    for (const std::string& fileName : g_resources.listDirectoryFiles(directory)) {
        std::string fullPath = directory.data() + "/"s + fileName;

        if (recursive && g_resources.directoryExists(fullPath)) {
            loadFiles(fullPath, true, contains);
            continue;
        }

        if (!g_resources.isFileType(fileName, "lua"))
            continue;

        if (!contains.empty() && fileName.find(contains) == std::string::npos)
            continue;

        try {
            g_lua.loadScript(fullPath);
            g_lua.call(0, 0);
        } catch (stdext::exception& e) {
            g_lua.pushString(e.what());
            g_lua.error();
        }
    }
}
