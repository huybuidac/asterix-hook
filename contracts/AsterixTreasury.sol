// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {UUPSUpgradeable} from "@openzeppelin/contracts/proxy/utils/UUPSUpgradeable.sol";
import {AccessControlDefaultAdminRulesUpgradeable} from "@openzeppelin/contracts-upgradeable/access/extensions/AccessControlDefaultAdminRulesUpgradeable.sol";
import {IHooks} from "v4-core/src/interfaces/IHooks.sol";
import {PoolKey} from "v4-core/src/types/PoolKey.sol";
import {Currency, CurrencyLibrary} from "v4-core/src/types/Currency.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IUniversalRouter} from "@uniswap/universal-router/contracts/interfaces/IUniversalRouter.sol";
import {Commands} from "@uniswap/universal-router/contracts/libraries/Commands.sol";
import {Actions} from "v4-periphery/src/libraries/Actions.sol";
import {IV4Router} from "v4-periphery/src/interfaces/IV4Router.sol";
import {IPermit2} from "@uniswap/permit2/src/interfaces/IPermit2.sol";
import {ReentrancyGuardUpgradeable} from "@openzeppelin/contracts-upgradeable/utils/ReentrancyGuardUpgradeable.sol";

contract AsterixTreasury is UUPSUpgradeable, AccessControlDefaultAdminRulesUpgradeable, ReentrancyGuardUpgradeable {
    bytes32 public constant BUY_BACK_ROLE = keccak256("BUY_BACK_ROLE");

    uint24 public constant FEE_TIER = 10000;
    int24 public constant TICK_SPACING = 200;

    address public deadAddress;
    IERC20 public asterixToken;
    IUniversalRouter public universalRouter;
    address public hook;
    IPermit2 public permit2;

    error InsufficientETHBalance();
    error InvalidHook();

    event BuyBackExecuted(uint256 ethAmount, uint256 tokenAmount);
    event FeeReceived(uint256 ethAmount);

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    receive() external payable {
        emit FeeReceived(msg.value);
    }

    function initialize(
        address _admin,
        address _asterixToken,
        address universalRouter_,
        address permit2_,
        address _deadAddress
    ) external initializer {
        __AccessControlDefaultAdminRules_init(1 days, _admin);

        asterixToken = IERC20(_asterixToken);
        universalRouter = IUniversalRouter(universalRouter_);
        permit2 = IPermit2(permit2_);
        deadAddress = _deadAddress;

        _grantRole(BUY_BACK_ROLE, _admin);
    }

    function _authorizeUpgrade(address) internal override onlyRole(DEFAULT_ADMIN_ROLE) {}

    function setHook(address _hook) external onlyRole(DEFAULT_ADMIN_ROLE) {
        hook = _hook;
    }

    /**
     * @dev Buy back tokens
     * This function swaps all ETH balance for the specified token
     */
    function buyBack(uint256 ethAmount, uint256 minTokensReceived) external nonReentrant onlyRole(BUY_BACK_ROLE) returns (uint256) {
        if (ethAmount > address(this).balance) {
            revert InsufficientETHBalance();
        }

        PoolKey memory poolKey = _poolKey();

        uint256 tokensReceived = _performSwap(poolKey, ethAmount, minTokensReceived);

        emit BuyBackExecuted(ethAmount, tokensReceived);
        return tokensReceived;
    }

    /**
     * @dev Perform a swap using Universal Router
     * @param poolKey The pool key for the swap
     * @param amountIn The amount of ETH to swap
     * @param minTokensReceived The minimum amount of output token to receive
     * @return The amount of output token received
     */
    function _performSwap(PoolKey memory poolKey, uint256 amountIn, uint256 minTokensReceived) internal returns (uint256) {
        uint256 tokenBalanceBefore = asterixToken.balanceOf(deadAddress);

        // Encode the Universal Router command
        bytes memory commands = abi.encodePacked(uint8(Commands.V4_SWAP));
        bytes[] memory inputs = new bytes[](1);

        // Encode V4Router actions
        bytes memory actions = abi.encodePacked(
            uint8(Actions.SWAP_EXACT_IN_SINGLE),
            uint8(Actions.SETTLE_ALL),
            uint8(Actions.TAKE)
        );

        // Prepare parameters for each action
        bytes[] memory params = new bytes[](3);
        params[0] = abi.encode(
            IV4Router.ExactInputSingleParams({
                poolKey: poolKey,
                zeroForOne: true, // swapping from currency0 (ETH) to currency1 (asterixToken)
                amountIn: uint128(amountIn),
                amountOutMinimum: uint128(minTokensReceived),
                hookData: bytes("")
            })
        );
        params[1] = abi.encode(poolKey.currency0, amountIn);
        params[2] = abi.encode(poolKey.currency1, deadAddress, 0);

        // Combine actions and params into inputs
        inputs[0] = abi.encode(actions, params);

        // Execute the swap using Universal Router
        universalRouter.execute{value: amountIn}(commands, inputs, block.timestamp);

        return asterixToken.balanceOf(deadAddress) - tokenBalanceBefore;
    }

    /**
     * @dev Create PoolKey for buyback swap (ETH/Token)
     * @return poolKey The pool key for the buyback swap
     */
    function _poolKey() internal view returns (PoolKey memory poolKey) {
        if (hook == address(0)) {
            revert InvalidHook();
        }
        poolKey = PoolKey({
            currency0: CurrencyLibrary.ADDRESS_ZERO,
            currency1: Currency.wrap(address(asterixToken)),
            fee: FEE_TIER,
            tickSpacing: TICK_SPACING,
            hooks: IHooks(hook)
        });
    }
}
