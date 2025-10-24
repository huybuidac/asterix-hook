// // SPDX-License-Identifier: MIT
// pragma solidity ^0.8.0;

// import {RoutingTestHelpers} from "v4-periphery/test/shared/RoutingTestHelpers.sol";
// import {Planner} from "v4-periphery/test/shared/Planner.sol";
// import {Actions} from "v4-periphery/src/libraries/Actions.sol";
// import {ActionConstants} from "v4-periphery/src/libraries/ActionConstants.sol";
// import {IV4Router} from "v4-periphery/src/interfaces/IV4Router.sol";

// contract V4RouterTest is RoutingTestHelpers {
//     address alice = makeAddr("ALICE");

//     function setUp() public {
//         setupRouterCurrenciesAndPoolsWithLiquidity();
//         plan = Planner.init();
//     }

//     /*//////////////////////////////////////////////////////////////
//                         ERC20 -> ERC20 EXACT INPUT
//     //////////////////////////////////////////////////////////////*/

//     function test_swapExactInputSingle_revertsForAmountOut() public {
//         uint256 amountIn = 1 ether;
//         uint256 expectedAmountOut = 992054607780215625;

//         // min amount out of 1 higher than the actual amount out
//         IV4Router.ExactInputSingleParams memory params =
//             IV4Router.ExactInputSingleParams(key0, true, uint128(amountIn), uint128(expectedAmountOut + 1), bytes(""));

//         plan = plan.add(Actions.SWAP_EXACT_IN_SINGLE, abi.encode(params));
//         bytes memory data = plan.finalizeSwap(key0.currency0, key0.currency1, ActionConstants.MSG_SENDER);

//         vm.expectRevert(
//             abi.encodeWithSelector(IV4Router.V4TooLittleReceived.selector, expectedAmountOut + 1, expectedAmountOut)
//         );
//         router.executeActions(data);
//     }

//     function test_swapExactInputSingle_zeroForOne_takeToMsgSender() public {
//         uint256 amountIn = 1 ether;
//         uint256 expectedAmountOut = 992054607780215625;

//         IV4Router.ExactInputSingleParams memory params =
//             IV4Router.ExactInputSingleParams(key0, true, uint128(amountIn), 0, bytes(""));

//         plan = plan.add(Actions.SWAP_EXACT_IN_SINGLE, abi.encode(params));
//         (uint256 inputBalanceBefore, uint256 outputBalanceBefore, uint256 inputBalanceAfter, uint256 outputBalanceAfter)
//         = _finalizeAndExecuteSwap(key0.currency0, key0.currency1, amountIn);

//         assertEq(currency0.balanceOf(address(router)), 0);
//         assertEq(currency1.balanceOf(address(router)), 0);

//         assertEq(inputBalanceBefore - inputBalanceAfter, amountIn);
//         assertEq(outputBalanceAfter - outputBalanceBefore, expectedAmountOut);
//     }
// }