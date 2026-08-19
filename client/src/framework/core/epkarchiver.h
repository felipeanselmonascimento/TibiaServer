/*
 * Archiver PhysFS do container .epk (ver epkcontainer.h).
 * Registra o formato no PhysFS para que .epk possa ser montado como search path.
 */

#pragma once

namespace epk {

// Registra o archiver .epk no PhysFS. Idempotente; chamar uma vez no init.
// Retorna true se registrado (ou já estava).
bool registerArchiver();

} // namespace epk
