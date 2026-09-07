/**
 * Opcodes do protocolo 15.25 (Canary). Portados de client/src/client/protocolcodes.h
 * conforme cada um e' implementado — a lista cresce com os milestones.
 */
export const ClientOpcode = {
  EnterGame: 0x0a,
  Ping: 0x1d,
  PingBack: 0x1e,
  WalkNorth: 0x65,
  WalkEast: 0x66,
  WalkSouth: 0x67,
  WalkWest: 0x68,
  Stop: 0x69,
  WalkNorthEast: 0x6a,
  WalkSouthEast: 0x6b,
  WalkSouthWest: 0x6c,
  WalkNorthWest: 0x6d,
} as const;

export const ServerOpcode = {
  LoginOrPendingState: 0x0a,
  EnterGame: 0x0f,
  LoginError: 0x14,
  Ping: 0x1d,
  PingBack: 0x1e,
  FullMap: 0x64,
  MapTopRow: 0x65,
  MapRightRow: 0x66,
  MapBottomRow: 0x67,
  MapLeftRow: 0x68,
  UpdateTile: 0x69,
  CreateOnMap: 0x6a,
  ChangeOnMap: 0x6b,
  DeleteOnMap: 0x6c,
  MoveCreature: 0x6d,
  FloorChangeUp: 0xbe,
  FloorChangeDown: 0xbf,
} as const;

export type ClientOpcodeValue = (typeof ClientOpcode)[keyof typeof ClientOpcode];
export type ServerOpcodeValue = (typeof ServerOpcode)[keyof typeof ServerOpcode];
