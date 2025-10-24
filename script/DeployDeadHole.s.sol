// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "forge-std/Script.sol";
import "forge-std/console.sol";
import {Hooks} from "@uniswap/v4-core/src/libraries/Hooks.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {HookMiner} from "@uniswap/v4-periphery/src/utils/HookMiner.sol";
import {AsterixHook} from "../contracts/AsterixHook.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {DeadHole} from "../contracts/DeadHole.sol";

contract DeployDeadHoleScript is Script {
    // CREATE2 Deployer address (same across all networks)
    address constant CREATE2_DEPLOYER = 0x4e59b44847b379578588920cA78FbF26c0B4956C;
    
    function setUp() public {}

    function run() public {
        address deployer = msg.sender;
        
        console.log("Deploying AsterixHook with deployer:", deployer);

        // Find the salt that produces the correct hook address
        // (address deadHoleAddress, bytes32 salt) = find(
        //     CREATE2_DEPLOYER,
        //     type(DeadHole).creationCode
        // );


        console.log("Creation code:");
        console.logBytes(abi.encodePacked(type(DeadHole).creationCode));
        console.log("Creation code hash:");
        console.logBytes32(keccak256(abi.encodePacked(type(DeadHole).creationCode)));

        // console.log("Found dead hole address:", deadHoleAddress);
        // console.log("Salt:", vm.toString(salt));

        address deadHoleAddress = 0xdeAD0000Ed90b157c37180bffD450B3448B06d94;
        bytes32 salt = 0x0aacf95fc6ee1dabd18b8f9cb6f690da71cbc6aaf484c0e14c4d3d905f03b544;

        // Deploy the hook
        vm.startBroadcast();
        
        DeadHole deadHole = new DeadHole{salt: salt}();

        vm.stopBroadcast();

        // Verify the deployment
        require(address(deadHole) == deadHoleAddress, "DeadHoleScript: dead hole address mismatch");

        console.log("DeadHole deployed successfully!");
        console.log("DeadHole address:", address(deadHole));
    }

        // Maximum number of iterations to find a salt, avoid infinite loops or MemoryOOG
    // (arbitrarily set)
    uint256 constant MAX_LOOP = 1000000;

    function find(address deployer,bytes memory creationCode)
        internal
        view
        returns (address, bytes32)
    {
        bytes memory creationCodeWithArgs = abi.encodePacked(creationCode);

        address hookAddress;
        for (uint256 salt; salt < MAX_LOOP; salt++) {
            hookAddress = computeAddress(deployer, salt, creationCodeWithArgs);

            if ((uint160(hookAddress) >> 128) == 0xDEAD0000) {
                return (hookAddress, bytes32(salt));
            }
        }
        revert("HookMiner: could not find salt");
    }

    /// @notice Precompute a contract address deployed via CREATE2
    /// @param deployer The address that will deploy the hook. In `forge test`, this will be the test contract `address(this)` or the pranking address
    /// In `forge script`, this should be `0x4e59b44847b379578588920cA78FbF26c0B4956C` (CREATE2 Deployer Proxy)
    /// @param salt The salt used to deploy the hook
    /// @param creationCodeWithArgs The creation code of a hook contract, with encoded constructor arguments appended. Example: `abi.encodePacked(type(Counter).creationCode, abi.encode(constructorArg1, constructorArg2))`
    function computeAddress(address deployer, uint256 salt, bytes memory creationCodeWithArgs)
        internal
        pure
        returns (address hookAddress)
    {
        return address(
            uint160(uint256(keccak256(abi.encodePacked(bytes1(0xFF), deployer, salt, keccak256(creationCodeWithArgs)))))
        );
    }
}
