import { task } from 'hardhat/config';
import { HardhatRuntimeEnvironment } from 'hardhat/types/hre';
import UpgradeTestnetModule from '../ignition/modules/UpgradeTestnet.js';
import { getModuleOptions } from '../scripts/CONFIG.js';

export const upgradeTask = task('upgrade', 'Upgrade contracts')
  .setAction(async () => {
    return {
      default: async (_, hre: HardhatRuntimeEnvironment) => {
        const connection = await hre.network.connect();
        const { ignition } = connection;
        if (hre.globalOptions.network === 'sepolia') {
          await ignition.deploy(UpgradeTestnetModule, getModuleOptions(hre.globalOptions.network));
        }
      },
    };
  })
  .build();
