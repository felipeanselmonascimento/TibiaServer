import { inflateSync } from "fflate";
import type { Inflate } from "@/core/protocol/framing/FrameCodec";

/** deflate cru (zlib windowBits -15), um stream por pacote — o que o Canary manda com o bit 31 */
export const fflateInflate: Inflate = (data) => inflateSync(data);
