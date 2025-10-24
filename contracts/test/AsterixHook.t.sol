// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Test} from "forge-std/Test.sol";
import {IHooks} from "@uniswap/v4-core/src/interfaces/IHooks.sol";
import {Hooks} from "@uniswap/v4-core/src/libraries/Hooks.sol";
import {TickMath} from "@uniswap/v4-core/src/libraries/TickMath.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {PoolId, PoolIdLibrary} from "@uniswap/v4-core/src/types/PoolId.sol";
import {CurrencyLibrary, Currency} from "@uniswap/v4-core/src/types/Currency.sol";
import {StateLibrary} from "@uniswap/v4-core/src/libraries/StateLibrary.sol";
import {LiquidityAmounts} from "@uniswap/v4-core/test/utils/LiquidityAmounts.sol";
import {IPositionManager} from "@uniswap/v4-periphery/src/interfaces/IPositionManager.sol";
import {Constants} from "@uniswap/v4-core/test/utils/Constants.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IERC721} from "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import {MockERC20} from "solmate/src/test/utils/mocks/MockERC20.sol";
import {EasyPosm} from "./utils/EasyPosm.sol";
import {Fixtures} from "./utils/Fixtures.sol";
import {AsterixHook} from "../AsterixHook.sol";
import {AsterixTreasury} from "../AsterixTreasury.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import {PoolSwapTest} from "@uniswap/v4-core/src/test/PoolSwapTest.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";
import {BalanceDelta, toBalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {AstToken} from "./AsterixToken.sol";
import {DN404Mirror} from "dn404/DN404Mirror.sol";
import {console2} from "forge-std/console2.sol";
import {DeadHole} from "../DeadHole.sol";

contract AsterixHookTest is Test, Fixtures {
    using EasyPosm for IPositionManager;
    using PoolIdLibrary for PoolKey;
    using CurrencyLibrary for Currency;
    using StateLibrary for IPoolManager;

    // uint160 private SQRT_PRICE = 25054144837504793118641380156960;

    AstToken asterixToken;

    PoolKey poolKey;
    AsterixHook hook;
    AsterixTreasury treasury;
    address deadAddress;
    PoolId poolId;

    uint256 tokenId;
    int24 tickLower;
    int24 tickUpper;

    uint256 treasuryFeeBps = 80000;
    uint256 mainTreasuryFeeBps = 10000;
    uint256 maxHookFee = 1e6;

    address private user = makeAddr("user");
    address private mainTreasury = makeAddr("mainTreasury");
    address private recipient = makeAddr("recipient");
    address private buyBackOperator = makeAddr("buyBackOperator");

    function setUp() public {
        _setupManagerAndRouters();
        _setupCurrencies();
        deadAddress = address(new DeadHole());
        _deployTreasury();
        _deployHook();
        _setupPoolAndLiquidity();

        asterixToken.setWhitelist(address(manager), true);

        vm.deal(user, 100 ether);
    }

    function testDeadAddressReceives1KAsterix() public {
        asterixToken.transfer(deadAddress, 1000 ether);
        assertEq(asterixToken.balanceOf(deadAddress), 1000 ether);
        uint256 nftBalance = IERC721(asterixToken.mirrorERC721()).balanceOf(deadAddress);
        assertEq(nftBalance, 0);
    }

    function testSwapExactEth2Token() public {
        // swap 1 ETH -> asterix token
        // 0.01 ETH fee -> LP fee
        // 8% token fee -> treasury
        // 1% token fee -> main treasury
        // 91% token fee -> recipient

        hook.setFees(treasuryFeeBps, mainTreasuryFeeBps);
        hook.setMainTreasury(mainTreasury);
        
        uint256 deadEtfBefore = asterixToken.balanceOf(deadAddress);
        uint256 mainTreasuryTokenBefore = asterixToken.balanceOf(mainTreasury);
        
        vm.startPrank(user);
        BalanceDelta swapDelta = swapNativeInput(poolKey, true, -int256(1 ether), Constants.ZERO_BYTES, 1 ether);
        vm.stopPrank();

        uint256 deadTokensReceived = asterixToken.balanceOf(deadAddress) - deadEtfBefore;
        uint256 mainTreasuryTokensReceived = asterixToken.balanceOf(mainTreasury) - mainTreasuryTokenBefore;

        assertApproxEqAbs(deadTokensReceived, uint256(int256(swapDelta.amount1())) * 8 / 91, 1, "Dead fee incorrect");
        assertApproxEqAbs(mainTreasuryTokensReceived, uint256(int256(swapDelta.amount1())) * 1 / 91, 1, "Main treasury fee incorrect");

        posm.collect(tokenId, 0, 0, recipient, block.timestamp, ZERO_BYTES);
        assertApproxEqAbs(recipient.balance, 1 ether / 100, 1, "Recipient fee incorrect");
    }

    function testSwapEth2ExactToken() public {
        // swap 1 ETH -> asterix token
        // 0.01 ETH fee -> LP fee
        // 8% token fee -> treasury
        // 1% token fee -> main treasury
        // 91% token fee -> recipient

        uint256 treasuryEthBefore = address(treasury).balance;
        uint256 mainTreasuryEthBefore = mainTreasury.balance;
        
        vm.startPrank(user);
        BalanceDelta swapDelta = swapNativeInput(poolKey, true, int256(2 ether), Constants.ZERO_BYTES, 3 ether);
        vm.stopPrank();

        uint256 treasuryEthReceived = address(treasury).balance - treasuryEthBefore;
        uint256 mainTreasuryEthReceived = mainTreasury.balance - mainTreasuryEthBefore;

        assertApproxEqAbs(treasuryEthReceived, uint256(-int256(swapDelta.amount0())) * 8 / 109, 1, "Treasury fee incorrect");
        assertApproxEqAbs(mainTreasuryEthReceived, uint256(-int256(swapDelta.amount0())) * 1 / 109, 1, "Main treasury fee incorrect");
    }

    function testBuyBack() public {
        testSwapExactEth2Token();
        testSwapEth2ExactToken();
        vm.startPrank(buyBackOperator);
        if (address(universalRouter) != address(0)) {
          vm.deal(address(treasury), 2 ether);
          uint256 tokensReceived = treasury.buyBack(1.5 ether, 0.01 ether);
          console2.log("tokensReceived", tokensReceived);
        }
        vm.stopPrank();
    }

    function _setupManagerAndRouters() internal {
        deployFreshManagerAndRouters();
        deployAndApprovePosm(manager);
    }

    function _setupCurrencies() internal {
        currency0 = Currency.wrap(address(0)); // Native ETH
        currency1 = mintAndApproveAsterixCurrency();
        asterixToken = AstToken(payable(Currency.unwrap(currency1)));
        approvePosmCurrency(currency1);
    }



    function mintAndApproveAsterixCurrency() internal returns (Currency currency) {
        AstToken token = new AstToken();
        address mirror = address(new DN404Mirror(address(this)));
        token.initialize(mirror);

        address[9] memory toApprove = [
            address(swapRouter),
            address(swapRouterNoChecks),
            address(modifyLiquidityRouter),
            address(modifyLiquidityNoChecks),
            address(donateRouter),
            address(takeRouter),
            address(claimsRouter),
            address(nestedActionRouter.executor()),
            address(actionsRouter)
        ];

        for (uint256 i = 0; i < toApprove.length; i++) {
            token.approve(toApprove[i], Constants.MAX_UINT256);
        }

        return Currency.wrap(address(token));
    }

    function _deployTreasury() internal {
        AsterixTreasury treasuryImpl = new AsterixTreasury();
        bytes memory data = abi.encodeWithSelector(
            AsterixTreasury.initialize.selector,
            address(this),
            address(asterixToken),
            address(universalRouter),
            address(permit2),
            deadAddress
        );
        ERC1967Proxy treasuryProxy = new ERC1967Proxy(address(treasuryImpl), data);
        treasury = AsterixTreasury(payable(address(treasuryProxy)));

        treasury.grantRole(treasury.BUY_BACK_ROLE(), buyBackOperator);
    }

    function _deployHook() internal {
        // Deploy the hook to an address with the correct flags
        address flags = address(
            uint160(
                Hooks.AFTER_SWAP_FLAG | Hooks.AFTER_SWAP_RETURNS_DELTA_FLAG
            ) ^ (0x4444 << 144) // Namespace the hook to avoid collisions
        );
        bytes memory constructorArgs = abi.encode(address(this), deadAddress, address(manager), address(treasury), address(mainTreasury));
        deployCodeTo("AsterixHook.sol:AsterixHook", constructorArgs, flags);
        hook = AsterixHook(flags);

        // Set the hook in treasury
        treasury.setHook(address(hook));
    }

    function _setupPoolAndLiquidity() internal {
        poolKey = PoolKey(currency0, currency1, 10000, 200, IHooks(hook));
        poolId = poolKey.toId();
        manager.initialize(poolKey, SQRT_PRICE_1_1);

        _provideInitialLiquidity();
    }

    function _provideInitialLiquidity() internal {
        // Provide full-range liquidity to the pool
        tickLower = TickMath.minUsableTick(poolKey.tickSpacing);
        tickUpper = TickMath.maxUsableTick(poolKey.tickSpacing);

        uint128 liquidityAmount = 1000 ether;
        // uint128 liquidityAmount = 3162277660168379386;

        (uint256 amount0Expected, uint256 amount1Expected) = LiquidityAmounts.getAmountsForLiquidity(
            SQRT_PRICE_1_1,
            TickMath.getSqrtPriceAtTick(tickLower),
            TickMath.getSqrtPriceAtTick(tickUpper),
            liquidityAmount
        );

        (tokenId,) = posm.mint(
            poolKey,
            tickLower,
            tickUpper,
            liquidityAmount,
            amount0Expected + 1,
            amount1Expected + 1,
            address(this),
            block.timestamp,
            ZERO_BYTES
        );
    }
}