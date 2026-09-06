/*
 * Copyright (c) 2010-2016 OTClient <https://github.com/edubart/otclient>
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

#ifdef __EMSCRIPTEN__

#include "platform.h"
#include <cstring>
#include <emscripten.h>
#include <emscripten/heap.h>
#include <malloc.h>
#include <unistd.h>
#include <fstream>
#include <unistd.h>
#include <framework/stdext/stdext.h>
#include <framework/core/eventdispatcher.h>
#include <errno.h>

#include <sys/stat.h>

void Platform::init(std::vector<std::string>& args)
{
    processArgs(args);
    setDevice({ Browser, OsUnknown });
}

void Platform::processArgs(std::vector<std::string>& /*args*/)
{
    //nothing todo, linux args are already utf8 encoded
}

bool Platform::spawnProcess(std::string process, const std::vector<std::string>& args)
{
    return false;
}

int Platform::getProcessId()
{
    return getpid();
}

bool Platform::isProcessRunning(const std::string_view /*name*/)
{
    return false;
}

bool Platform::killProcess(const std::string_view /*name*/)
{
    return false;
}

std::string Platform::getTempPath()
{
    return std::filesystem::temp_directory_path();
}

std::string Platform::getCurrentDir()
{
    return std::filesystem::current_path();
}

bool Platform::copyFile(std::string from, std::string to)
{
    return std::filesystem::copy_file(from, to);
}

bool Platform::fileExists(std::string file)
{
    return std::filesystem::exists(file);
}

bool Platform::removeFile(std::string file)
{
    return std::filesystem::remove(file);
}

ticks_t Platform::getFileModificationTime(std::string file)
{
    return 0;
}

// Abre a URL numa aba nova pela pagina (window.otcOpenUrl em tools/web/webinput.js:
// tenta window.open e, se o navegador bloquear o popup — o toque chega aqui pela
// thread do jogo, fora do gesto —, mostra um botao na pagina para o usuario tocar).
// E' o que faz Google login, "Create account" e "Forgot password" funcionarem no web.
bool Platform::openUrl(std::string url, bool now)
{
    if (url.empty())
        return false;
    char* copy = strdup(url.c_str()); // o JS roda depois do retorno: copia no heap
    MAIN_THREAD_ASYNC_EM_ASM({
        var u = UTF8ToString($0);
        if (typeof _free === "function") _free($0);
        if (window.otcOpenUrl) window.otcOpenUrl(u);
        else window.open(u, "_blank");
    }, copy);
    return true;
}

bool Platform::openDir(std::string path, bool now)
{
    return true;
}

std::string Platform::getCPUName()
{
    return std::string();
}

// heap WASM: fixo (sem ALLOW_MEMORY_GROWTH — ver src/CMakeLists.txt); o "total"
// e' o tamanho dele e o "uso" e' o que o dlmalloc tem alocado — e' isso que estoura
// no "Cannot enlarge memory arrays (OOM)"
double Platform::getTotalSystemMemory()
{
    // ate' onde o alocador ja' avancou no heap (sbrk): e' ESTE numero que, ao
    // passar do heap fixo, vira o "Cannot enlarge memory arrays (OOM)" — o
    // mallinfo abaixo diz o que esta' vivo, mas o alocador nao devolve paginas
    return static_cast<double>(reinterpret_cast<uintptr_t>(sbrk(0)));
}

double Platform::getMemoryUsage()
{
    const auto info = mallinfo();
    return static_cast<double>(static_cast<size_t>(info.uordblks));
}

std::string Platform::getOSName()
{
    return "browser";
}

std::string Platform::traceback(const std::string_view where, int level, int maxDepth)
{
    return "";
}


#endif
