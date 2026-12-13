// SPDX-License-Identifier: MIT
pragma solidity 0.8.34;

contract ValidatorStaking {
    mapping(address => uint256) public stakes;
    bool private _withdrawEntered;

    event Staked(address indexed validator, uint256 amount);
    event Withdrawn(address indexed validator, uint256 amount);

    modifier nonReentrantWithdraw() {
        require(!_withdrawEntered, "Reentrant withdrawal");
        _withdrawEntered = true;
        _;
        _withdrawEntered = false;
    }

    function stake() external payable {
        require(msg.value > 0, "Invalid stake amount");
        stakes[msg.sender] += msg.value;
        emit Staked(msg.sender, msg.value);
    }

    function withdraw(uint256 amount) external nonReentrantWithdraw {
        require(amount > 0, "Invalid withdraw amount");
        uint256 available = stakes[msg.sender];
        require(available >= amount, "Insufficient stake");

        // Checks-effects-interactions: update accounting before calling receiver.
        stakes[msg.sender] = available - amount;

        // Emit before the external call to avoid post-call state/event interactions.
        // If the transfer fails, the revert rolls this event back as well.
        emit Withdrawn(msg.sender, amount);

        (bool success, ) = payable(msg.sender).call{value: amount}("");
        require(success, "Transfer failed");
    }
}
