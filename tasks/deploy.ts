import { task } from 'hardhat/config';
import { HardhatRuntimeEnvironment } from 'hardhat/types/hre';
import { NetworkConnection } from 'hardhat/types/network';
import { getConfig } from '../scripts/CONFIG.js';
import AsterixTreasury from '../ignition/modules/AsterixTreasury.js';

export const deployTask = task('deploy', 'Deploy the contract')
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
  universalRouter: string 
  deadAddress: string 
  permit2: string 
}, connection: NetworkConnection) {
  const { admin, asterix, permit2, poolManager, universalRouter, deadAddress } = args;
  const { ignition } = connection;

  const result = await ignition.deploy(AsterixTreasury, {
    parameters: {
      AsterixTreasuryModule: { admin, poolManager, asterix, universalRouter, permit2, deadAddress },
    },
  });

  return result;
}
