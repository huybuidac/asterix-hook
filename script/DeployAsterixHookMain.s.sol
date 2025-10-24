// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "forge-std/Script.sol";
import "forge-std/console.sol";
import {Hooks} from "@uniswap/v4-core/src/libraries/Hooks.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {HookMiner} from "@uniswap/v4-periphery/src/utils/HookMiner.sol";
import {AsterixHook} from "../contracts/AsterixHook.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract DeployAsterixHookScript is Script {
    // CREATE2 Deployer address (same across all networks)
    address constant CREATE2_DEPLOYER = 0x4e59b44847b379578588920cA78FbF26c0B4956C;
    
    // Uniswap mainnet addresses
    address constant POOLMANAGER = 0x000000000004444c5dc75cB358380D2e3dE08A90; // Mainnet
    address constant UNIVERSAL_ROUTER = 0x66a9893cC07D91D95644AEDD05D03f95e1dBA8Af; // Mainnet

    // Asterix addresses
    address constant ADMIN = 0x515192d819DA9B6924612b21aC7b152316717392; // Mainnet
    address constant TREASURY = 0x424252a4890BbBE3Aa66803899e0D74d8f61009D; // Mainnet
    address constant MAIN_TREASURY = 0x8b28E04e44cAE7794ee311ccfEa9F109f4CC7193; // Mainnet
    address constant DEAD_ADDRESS = 0xdeAD0000Ed90b157c37180bffD450B3448B06d94; // Mainnet

    function setUp() public {}

    function run() public {
        address deployer = msg.sender;
        
        console.log("Deploying AsterixHook with deployer:", deployer);
        console.log("PoolManager:", POOLMANAGER);

        // Define hook flags based on the hook permissions
        // AsterixHook uses: afterSwap: true, afterSwapReturnDelta: true
        uint160 flags = uint160(
            Hooks.AFTER_SWAP_FLAG |
            Hooks.AFTER_SWAP_RETURNS_DELTA_FLAG
        );

        // Prepare constructor arguments
        bytes memory constructorArgs = abi.encode(
            ADMIN,
            DEAD_ADDRESS,
            IPoolManager(POOLMANAGER),
            TREASURY,
            MAIN_TREASURY
        );

        // Find the salt that produces the correct hook address
        (address hookAddress, bytes32 salt) = HookMiner.find(
            CREATE2_DEPLOYER,
            flags,
            type(AsterixHook).creationCode,
            constructorArgs
        );

        console.log("Found hook address:", hookAddress);
        console.log("Salt:", vm.toString(salt));

        // Deploy the hook
        vm.startBroadcast();
        
        AsterixHook asterixHook = new AsterixHook{salt: salt}(
            ADMIN,
            DEAD_ADDRESS,
            IPoolManager(POOLMANAGER),
            TREASURY,
            MAIN_TREASURY
        );

        vm.stopBroadcast();

        // Verify the deployment
        require(address(asterixHook) == hookAddress, "AsterixHookScript: hook address mismatch");
        
        console.log("AsterixHook deployed successfully!");
        console.log("Hook address:", address(asterixHook));
        console.log("Hook flags:", flags);
        
        // Verify hook permissions
        Hooks.Permissions memory permissions = asterixHook.getHookPermissions();
        console.log("Hook permissions:");
        console.log("  afterSwap:", permissions.afterSwap);
        console.log("  afterSwapReturnDelta:", permissions.afterSwapReturnDelta);
    }
}
