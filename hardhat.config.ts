import type { HardhatUserConfig } from "hardhat/config";

import hardhatToolboxViemPlugin from "@nomicfoundation/hardhat-toolbox-viem";
import {deployTask} from './tasks/deploy.js'
import {upgradeTask} from './tasks/upgrade.js'
import {deployAstTask} from './tasks/deploy_ast.js'
import { configVariable } from "hardhat/config";

const config: HardhatUserConfig = {
  plugins: [hardhatToolboxViemPlugin],
  tasks: [deployTask, upgradeTask, deployAstTask],
  verify: {
    etherscan: {
      apiKey: configVariable('ETHERSCAN_API_KEY'),
    },
  },
  solidity: {
    npmFilesToBuild: [
      '@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol',
      '@openzeppelin/contracts/proxy/beacon/UpgradeableBeacon.sol',
    ],
    profiles: {
      default: {
        compilers: [
          // {version: "0.8.24"},
          {version: "0.8.26"},
          // {version: "0.8.28"}
        ],
      },
      production: {
        compilers: [
          // {
          //   version: "0.8.24", 
          //     settings: {
          //     optimizer: {
          //       enabled: true,
          //       runs: 200,
          //     },
          //   },
          // },
          {
            version: "0.8.26", 
              settings: {
              optimizer: {
                enabled: true,
                runs: 200,
              },
            },
          },
        //   {
        //     version: "0.8.28", 
        //     settings: {
        //       optimizer: {
        //         enabled: true,
        //         runs: 200,
        //       },
        //     },
        // }
      ],
      },
    },
  },
  networks: {
    hardhatMainnet: {
      type: "edr-simulated",
      chainType: "l1",
    },
    hardhatOp: {
      type: "edr-simulated",
      chainType: "op",
    },
    sepolia: {
      type: "http",
      chainType: "l1",
      chainId: 11155111,
      url: configVariable("SEPOLIA_RPC"),
      accounts: [configVariable("ASTERIX_DEV_PK"), configVariable("ASTERIX_BUYTER_PK")],
    },
    mainnet: {
      type: "http",
      chainType: "l1",
      chainId: 1,
      url: configVariable("MAINNET_RPC"),
      accounts: [configVariable("ASTERIX_MAIN_PK_FINAL")],
      // accounts: [configVariable("ASTERIX_MAIN_PK")],
    },
  },
  ignition: {
    requiredConfirmations: 1,
  }
};

export default config;
