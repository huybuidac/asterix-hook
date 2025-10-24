import { buildModule } from "@nomicfoundation/hardhat-ignition/modules";
import {  } from "@nomicfoundation/hardhat-ignition"
import { keccak256, toHex } from "viem";

export default buildModule("AsterixTreasuryModule", (m) => {
  const admin = m.getParameter('admin')
  const poolManager = m.getParameter('poolManager')

  const astToken = m.contract("AstToken", []);
  const astMirror = m.contract("AstMirror", [admin]);

  m.call(astToken, 'initialize', [astMirror]);

  return { astToken, astMirror };
});
