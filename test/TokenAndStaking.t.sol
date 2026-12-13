// SPDX-License-Identifier: MIT
pragma solidity 0.8.34;

import {Test} from "forge-std/Test.sol";
import {TINERTIA} from "../contracts/TINERTIA.sol";
import {USDTA} from "../contracts/USDTa.sol";
import {USDCA} from "../contracts/USDCa.sol";
import {ValidatorStaking} from "../ValidatorStaking.sol";

contract TokenSupplyTest is Test {
    function testTinertiaInitialSupplyAndMetadata() public {
        TINERTIA token = new TINERTIA();
        uint256 expected = 150_000_000_000 * 1e18;
        assertEq(token.name(), "TINERTIA");
        assertEq(token.symbol(), "TINERTIA");
        assertEq(token.totalSupply(), expected);
        assertEq(token.balanceOf(address(this)), expected);
    }

    function testTinertiaBurnReducesSupply() public {
        TINERTIA token = new TINERTIA();
        token.burn(25e18);
        assertEq(token.totalSupply(), 150_000_000_000 * 1e18 - 25e18);
        assertEq(token.balanceOf(address(this)), 150_000_000_000 * 1e18 - 25e18);
    }

    function testFuzzTinertiaBurn(uint96 rawAmount) public {
        TINERTIA token = new TINERTIA();
        uint256 amount = bound(uint256(rawAmount), 0, token.totalSupply());
        uint256 beforeSupply = token.totalSupply();
        token.burn(amount);
        assertEq(token.totalSupply(), beforeSupply - amount);
        assertEq(token.balanceOf(address(this)), beforeSupply - amount);
    }

    function testUSDTAInitialSupplyAndMetadata() public {
        USDTA token = new USDTA();
        uint256 expected = 10_000_000_000 * 1e18;
        assertEq(token.name(), "USDT Arta");
        assertEq(token.symbol(), "USDT.a");
        assertEq(token.totalSupply(), expected);
        assertEq(token.balanceOf(address(this)), expected);
    }

    function testUSDCAInitialSupplyAndRecoveryWallet() public {
        USDCA token = new USDCA();
        uint256 expected = 200_000_000_000 * 1e18;
        assertEq(token.name(), "USDC.a");
        assertEq(token.symbol(), "USDC.a");
        assertEq(token.totalSupply(), expected);
        assertEq(token.balanceOf(address(this)), expected);
        assertEq(token.recoveryWallet(), address(this));
    }

    function testUSDCARecoverETHOnlyRecoveryWallet() public {
        USDCA token = new USDCA();
        vm.deal(address(token), 1 ether);
        vm.prank(address(0xBEEF));
        vm.expectRevert(USDCA.Unauthorized.selector);
        token.recoverETH();
    }

    function testUSDCARecoverETHTransfersBalance() public {
        USDCA token = new USDCA();
        vm.deal(address(token), 1 ether);
        uint256 beforeBalance = address(this).balance;
        token.recoverETH();
        assertEq(address(token).balance, 0);
        assertEq(address(this).balance, beforeBalance + 1 ether);
    }

    receive() external payable {}
}

contract ValidatorStakingTest is Test {
    ValidatorStaking private staking;
    address private alice = address(0xA11CE);
    address private bob = address(0xB0B);

    function setUp() public {
        staking = new ValidatorStaking();
        vm.deal(alice, 10 ether);
        vm.deal(bob, 10 ether);
    }

    function testStakeRecordsBalanceAndContractFunds() public {
        vm.prank(alice);
        staking.stake{value: 3 ether}();
        assertEq(staking.stakes(alice), 3 ether);
        assertEq(address(staking).balance, 3 ether);
    }

    function testStakeRejectsZero() public {
        vm.prank(alice);
        vm.expectRevert(bytes("Invalid stake amount"));
        staking.stake{value: 0}();
    }

    function testWithdrawReturnsOnlyCallersStake() public {
        vm.prank(alice);
        staking.stake{value: 3 ether}();
        vm.prank(bob);
        staking.stake{value: 2 ether}();

        uint256 beforeBalance = alice.balance;
        vm.prank(alice);
        staking.withdraw(1 ether);

        assertEq(alice.balance, beforeBalance + 1 ether);
        assertEq(staking.stakes(alice), 2 ether);
        assertEq(staking.stakes(bob), 2 ether);
        assertEq(address(staking).balance, 4 ether);
    }

    function testWithdrawRejectsAmountAboveStake() public {
        vm.prank(alice);
        staking.stake{value: 1 ether}();
        vm.prank(alice);
        vm.expectRevert(bytes("Insufficient stake"));
        staking.withdraw(2 ether);
    }

    function testWithdrawRejectsZero() public {
        vm.prank(alice);
        staking.stake{value: 1 ether}();
        vm.prank(alice);
        vm.expectRevert(bytes("Invalid withdraw amount"));
        staking.withdraw(0);
    }

    function testFuzzStakeAndWithdraw(uint96 rawStake, uint96 rawWithdraw) public {
        uint256 stakeAmount = bound(uint256(rawStake), 1, 10 ether);
        uint256 withdrawAmount = bound(uint256(rawWithdraw), 1, stakeAmount);

        vm.prank(alice);
        staking.stake{value: stakeAmount}();
        vm.prank(alice);
        staking.withdraw(withdrawAmount);

        assertEq(staking.stakes(alice), stakeAmount - withdrawAmount);
        assertEq(address(staking).balance, stakeAmount - withdrawAmount);
    }

    function testContractReceiverCanWithdrawWithMoreThan2300Gas() public {
        GasHungryStaker receiver = new GasHungryStaker(staking);
        vm.deal(address(this), 2 ether);
        receiver.deposit{value: 1 ether}();
        receiver.withdraw(1 ether);
        assertEq(receiver.received(), 1 ether);
        assertEq(staking.stakes(address(receiver)), 0);
    }

    function testReentrantWithdrawIsRejected() public {
        ReentrantStaker attacker = new ReentrantStaker(staking);
        vm.deal(address(this), 2 ether);
        attacker.deposit{value: 1 ether}();
        attacker.attackWithdraw(1 ether);
        assertEq(staking.stakes(address(attacker)), 0);
        assertEq(address(staking).balance, 0);
        assertFalse(attacker.reentrySucceeded());
        assertEq(attacker.received(), 1 ether);
    }
}

contract GasHungryStaker {
    ValidatorStaking private immutable staking;
    uint256 public received;

    constructor(ValidatorStaking staking_) {
        staking = staking_;
    }

    function deposit() external payable {
        staking.stake{value: msg.value}();
    }

    function withdraw(uint256 amount) external {
        staking.withdraw(amount);
    }

    receive() external payable {
        received += msg.value;
    }
}

contract ReentrantStaker {
    ValidatorStaking private immutable staking;
    uint256 public received;
    bool public reentrySucceeded;

    constructor(ValidatorStaking staking_) {
        staking = staking_;
    }

    function deposit() external payable {
        staking.stake{value: msg.value}();
    }

    function attackWithdraw(uint256 amount) external {
        staking.withdraw(amount);
    }

    receive() external payable {
        received += msg.value;
        (reentrySucceeded, ) = address(staking).call(
            abi.encodeCall(ValidatorStaking.withdraw, (1))
        );
    }
}
