// SPDX-License-Identifier: MIT
pragma solidity 0.8.34;

import {StdInvariant} from "forge-std/StdInvariant.sol";
import {Test} from "forge-std/Test.sol";
import {ValidatorStaking} from "../ValidatorStaking.sol";

contract StakingHandler is Test {
    ValidatorStaking private immutable staking;
    address[3] public actors;

    constructor(ValidatorStaking staking_) {
        staking = staking_;
        actors = [address(0xA11CE), address(0xB0B), address(0xCAFE)];
    }

    function deposit(uint8 actorSeed, uint96 rawAmount) external {
        address actor = actors[bound(uint256(actorSeed), 0, actors.length - 1)];
        uint256 amount = bound(uint256(rawAmount), 1, 5 ether);
        vm.deal(actor, actor.balance + amount);
        vm.prank(actor);
        staking.stake{value: amount}();
    }

    function withdraw(uint8 actorSeed, uint96 rawAmount) external {
        address actor = actors[bound(uint256(actorSeed), 0, actors.length - 1)];
        uint256 available = staking.stakes(actor);
        if (available == 0) return;
        uint256 amount = bound(uint256(rawAmount), 1, available);
        vm.prank(actor);
        staking.withdraw(amount);
    }

    function totalRecordedStake() external view returns (uint256 total) {
        for (uint256 i; i < actors.length; ++i) {
            total += staking.stakes(actors[i]);
        }
    }
}

contract ValidatorStakingInvariantTest is StdInvariant, Test {
    ValidatorStaking private staking;
    StakingHandler private handler;

    function setUp() public {
        staking = new ValidatorStaking();
        handler = new StakingHandler(staking);
        targetContract(address(handler));
    }

    function invariant_contractBalanceEqualsAllRecordedStakes() public view {
        assertEq(address(staking).balance, handler.totalRecordedStake());
    }
}
