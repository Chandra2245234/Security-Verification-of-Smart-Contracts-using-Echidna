pragma solidity ^0.8.22;
// SPDX-License-Identifier: UNLICENSED

// REMOVED: import "Taxpayer.sol"; (Circularity Fix)

// ADDED: Interface to talk to Taxpayer without importing the file
interface ITaxpayer {
    function setTaxAllowance(uint) external;
    function isContract() external view returns (bool);
    function age() external view returns (uint);
}

contract Lottery {
    address owner;
    mapping (address => bytes32) commits;
    mapping (address => uint) reveals;
    address[] revealed;
    
    // ADDED: Mapping to prevent double participation
    mapping (address => bool) public hasParticipated; 

    uint256 startTime;
    uint256 revealTime;
    uint256 endTime;
    uint256 period;
    bool iscontract;

    constructor(uint p) {
        period = p;
        startTime = 0;
        endTime = 0;
        iscontract = true;
    } 

    function startLottery() public {
        require (startTime == 0, "Lottery already active"); // CHANGED: Added error message
        startTime = block.timestamp;
        revealTime = startTime + period;
        endTime = revealTime + period;
    }

    function commit(bytes32 y) public {
        require(block.timestamp >= startTime && block.timestamp < revealTime, "Not commit phase"); // CHANGED: strict phase check
        
        // ADDED: Prevent double commitment
        require(!hasParticipated[msg.sender], "Already joined"); 

        // ADDED: Strict PDF Requirement - Check if sender is a valid Taxpayer contract
        try ITaxpayer(msg.sender).isContract() returns (bool isC) {
            require(isC, "Must be a Taxpayer contract");
        } catch {
            revert("Not a Taxpayer contract");
        }

        // ADDED: Strict PDF Requirement - Users must be UNDER 65
        try ITaxpayer(msg.sender).age() returns (uint participantAge) {
            require(participantAge < 65, "Must be under 65");
        } catch {
            revert("Could not verify age");
        }

        commits[msg.sender] = y;
        hasParticipated[msg.sender] = true; // ADDED: Mark as participated
    }

    function reveal(uint256 rev) public {
        require(block.timestamp >= revealTime && block.timestamp < endTime, "Not reveal phase"); // CHANGED: strict phase check
        
        // ADDED: Ensure they actually committed
        require(hasParticipated[msg.sender], "Did not commit");
        
        // Check hash
        require(keccak256(abi.encode(rev)) == commits[msg.sender], "Invalid secret");
        
        revealed.push(msg.sender);
        reveals[msg.sender] = uint(rev);
    }

    function endLottery() public {
        require(block.timestamp >= endTime, "Lottery not ended");
        require(revealed.length > 0, "No participants"); // ADDED: Safety check

        uint total = 0;
        for (uint i = 0; i < revealed.length; i++)
            total += reveals[revealed[i]];
        
        // CHANGED: Use Interface to set allowance
        ITaxpayer(revealed[total % revealed.length]).setTaxAllowance(7000);
        
        // ADDED: Cleanup to allow next lottery
        _reset();
    }

    // ADDED: Helper to reset state for the next round
    function _reset() internal {
        for (uint i = 0; i < revealed.length; i++) {
            delete commits[revealed[i]];
            delete reveals[revealed[i]];
            delete hasParticipated[revealed[i]];
        }
        delete revealed;
        startTime = 0;
        revealTime = 0;
        endTime = 0;
    }

    function isContract() public view returns(bool) {
        return iscontract;
    }
}