import { buildModule } from "@nomicfoundation/hardhat-ignition/modules";
import { keccak256, toHex } from "viem";

export default buildModule("AsterixTreasuryModule", (m) => {
  const admin = m.getParameter('admin')
  const asterix = m.getParameter('asterix')
  const universalRouter = m.getParameter('universalRouter')
  const permit2 = m.getParameter('permit2')
  const deadAddress = m.getParameter('deadAddress')

  const treasuryImpl = m.contract("AsterixTreasury", [], { id: 'AsterixTreasuryImpl' });
  const treasuryProxy = m.contract(
    'ERC1967Proxy',
    [treasuryImpl, m.encodeFunctionCall(treasuryImpl, 'initialize', [admin, asterix, universalRouter, permit2, deadAddress])],
    {
      id: 'AsterixTreasuryProxy',
    }
  );
  const treasury = m.contractAt('AsterixTreasury', treasuryProxy);

  return { treasury };
});
