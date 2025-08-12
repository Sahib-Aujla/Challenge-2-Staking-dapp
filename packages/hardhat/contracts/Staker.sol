// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import "hardhat/console.sol";
import "./ExampleExternalContract.sol";

contract Staker {
    ExampleExternalContract public exampleExternalContract;
    mapping(address => uint256) public balances;
    uint256 public constant threshold = 1 ether;
    uint public deadline = block.timestamp + 30 seconds;
    bool public openForWithdraw = false;

    event Stake(address indexed staker, uint256 amount);

    constructor(address exampleExternalContractAddress) {
        exampleExternalContract = ExampleExternalContract(exampleExternalContractAddress);
    }

    modifier notCompleted() {
        require(!exampleExternalContract.completed(), "Staking already completed");
        _;
    }

    function stake() public payable notCompleted {
        
        console.log("Executing with deadline:", deadline);
        console.log("block timestamp:", block.timestamp);
        require(block.timestamp < deadline, "Deadline has passed");
        require(msg.value > 0, "Must stake some ether");
        balances[msg.sender] += msg.value;
        emit Stake(msg.sender, msg.value);
    }

    function execute() public notCompleted {
        console.log("Executing with deadline:", deadline);
        console.log("block timestamp:", block.timestamp);
        require(block.timestamp >= deadline, "Deadline not yet reached");
        
        if (address(this).balance >= threshold) {
            exampleExternalContract.complete{value: address(this).balance}();
        } else {
            openForWithdraw = true;
        }
    }

    function withdraw() public notCompleted {
        require(openForWithdraw, "Withdrawals not enabled");
        require(block.timestamp >= deadline, "Deadline not yet reached");
        
        uint256 amount = balances[msg.sender];
        require(amount > 0, "No balance to withdraw");
        
        balances[msg.sender] = 0;
        (bool success, ) = payable(msg.sender).call{value: amount}("");
        require(success, "Transfer failed");
    }

    function timeLeft() public view returns (uint256) {
        return block.timestamp >= deadline ? 0 : deadline - block.timestamp;
    }

    receive() external payable {
        stake();
    }
}