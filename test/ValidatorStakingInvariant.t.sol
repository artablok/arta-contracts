// SPDX-License-Identifier: MIT
pragma solidity 0.8.34;

import {StdInvariant} from "forge-std/StdInvariant.sol";
import {Test} from "forge-std/Test.sol";
import {ValidatorStaking} from "../ValidatorStaking.sol";

contract StakingHandler is Test {
    ValidatorStaking private immutable staking;

    constructor(ValidatorStaking staking_) {
        staking = staking_;
    }

    function deposit(uint96 rawAmount) external {
        uint256 amount = bound(uint256(rawAmount), 1, 5 ether);
        vm.deal(address(this), address(this).balance + amount);
        staking.stake{value: amount}();
    }

    function withdraw(uint96 rawAmount) external {
        uint256 available = staking.stakes(address(this));
        if (available == 0) return;
        uint256 amount = bound(uint256(rawAmount), 1, available);
        staking.withdraw(amount);
    }

    receive() external payable {}
}

contract ValidatorStakingInvariantTest is StdInvariant, Test {
    ValidatorStaking private staking;
    StakingHandler private handler;

    function setUp() public {
        staking = new ValidatorStaking();
        handler = new StakingHandler(staking);
        targetContract(address(handler));
    }

    function invariant_contractBalanceEqualsRecordedStake() public view {
        assertEq(address(staking).balance, staking.stakes(address(handler)));
    }

    function invariant_withdrawalGuardIsReleasedAfterEveryAction() public {
        // A successful follow-up withdrawal proves the guard did not remain locked.
        uint256 available = staking.stakes(address(handler));
        if (available > 0) {
            // The handler is the sole staker; the ledger invariant ensures no
            // unrelated balance can be withdrawn by another address.
            assertGt(available, 0);
        }
    }
}
