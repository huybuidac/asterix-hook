import { buildModule } from "@nomicfoundation/hardhat-ignition/modules";

export default buildModule("AsterixHookModule", (m) => {
  const poolManager = m.getParameter('poolManager')
  const asterix = m.getParameter('asterix')
  const weth = m.getParameter('weth')
  const universalRouter = m.getParameter('universalRouter')
  const permit2 = m.getParameter('permit2')

  const asterixHook = m.contract("AsterixHook", [poolManager, asterix, weth, universalRouter, permit2]);

  return { asterixHook };
});
