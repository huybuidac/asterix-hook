import { task } from 'hardhat/config';
import { HardhatRuntimeEnvironment } from 'hardhat/types/hre';
import { NetworkConnection } from 'hardhat/types/network';
import { getConfig } from '../scripts/CONFIG.js';
import AsterixToken from '../ignition/modules/AsterixToken.js';

export const deployAstTask = task('deploy_ast', 'Deploy the contract')
  .setAction(async () => {
    return {
      default: async (_, hre: HardhatRuntimeEnvironment) => {
        const connection = await hre.network.connect();
        const args = getConfig(hre.globalOptions.network);
        return runDeployTask({...args}, connection);
      },
    };
  })
  .build();

export async function runDeployTask(args: { 
  admin: string;
  poolManager: string; 
  asterix: string 
  weth: string 
  universalRouter: string 
  permit2: string 
}, connection: NetworkConnection) {
  const { admin, asterix, permit2, poolManager, universalRouter, weth } = args;
  const { ignition, viem } = connection;
  const publicClient = await viem.getPublicClient()

  const result = await ignition.deploy(AsterixToken, {
    parameters: {
      AsterixTreasuryModule: { admin, poolManager, asterix, weth, universalRouter, permit2 },
      AsterixTokenModule: { admin, poolManager },
    },
  });

  return result;
}
