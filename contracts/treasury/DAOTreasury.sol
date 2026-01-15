// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/// @title DAO Treasury
/// @author Project Author
/// @notice Manages ETH deposits, withdrawals, and voting power for the DAO
/// @dev Voting power is calculated using square root logic to prevent whale dominance
contract DAOTreasury {
    /// @notice Mapping of member address to ETH balance deposited
    mapping(address => uint256) public balances;

    /// @notice Emitted when a member deposits ETH
    /// @param member Address of the depositor
    /// @param amount Amount of ETH deposited
    event Deposit(address indexed member, uint256 amount);

    /// @notice Emitted when ETH is transferred from the treasury
    /// @param to Recipient address
    /// @param amount Amount of ETH transferred
    event Transfer(address indexed to, uint256 amount);

    /// @notice Allows a member to deposit ETH into the DAO treasury
    /// @dev ETH sent with the transaction is credited to the sender
    function deposit() external payable {
        require(msg.value > 0, "Must deposit ETH");
        balances[msg.sender] += msg.value;
        emit Deposit(msg.sender, msg.value);
    }

    /// @notice Returns the voting power of a member
    /// @dev Uses square root of deposited ETH to reduce whale dominance
    /// @param member Address of the DAO member
    /// @return votingPower Calculated voting power
    function getVotingPower(address member) external view returns (uint256 votingPower) {
        return sqrt(balances[member]);
    }

    /// @notice Transfers ETH from the treasury to a recipient
    /// @dev Intended to be called by Governance after proposal execution
    /// @param to Recipient address
    /// @param amount Amount of ETH to transfer
    function transferETH(address payable to, uint256 amount) external {
        require(address(this).balance >= amount, "Insufficient treasury balance");
        (bool success, ) = to.call{value: amount}("");
        require(success, "ETH transfer failed");
        emit Transfer(to, amount);
    }

    /// @notice Calculates square root of a number
    /// @dev Internal utility function
    /// @param x Input number
    /// @return y Square root of input
    function sqrt(uint256 x) internal pure returns (uint256 y) {
        if (x == 0) return 0;
        uint256 z = (x + 1) / 2;
        y = x;
        while (z < y) {
            y = z;
            z = (x / z + z) / 2;
        }
    }
}
