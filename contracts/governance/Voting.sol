// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/// @title DAO Treasury Interface
/// @notice Used by Voting contract to fetch voting power
interface IDAOTreasury {
    /// @notice Returns voting power of a DAO member
    /// @param member Address of the member
    /// @return Voting power based on stake
    function getVotingPower(address member) external view returns (uint256);
}

/// @title Governance Interface
/// @notice Used to verify whether voting is active for a proposal
interface IGovernance {
    /// @notice Checks if voting is active for a proposal
    /// @param proposalId ID of the proposal
    /// @return True if voting is active
    function isVotingActive(uint256 proposalId) external view returns (bool);
}

/// @title DAO Voting Contract
/// @author Project Author
/// @notice Handles weighted voting for DAO proposals
/// @dev Voting power is fetched from the DAO Treasury
contract Voting {
    /// @notice Types of votes supported
    enum VoteType {
        FOR,
        AGAINST,
        ABSTAIN
    }

    /// @notice Reference to the DAO Treasury contract
    IDAOTreasury public treasury;

    /// @notice Reference to the Governance contract
    IGovernance public governance;

    /// @notice Tracks whether a voter has voted for a proposal
    /// @dev proposalId => voter => hasVoted
    mapping(uint256 => mapping(address => bool)) public hasVoted;

    /// @notice Total FOR votes per proposal
    mapping(uint256 => uint256) public forVotes;

    /// @notice Total AGAINST votes per proposal
    mapping(uint256 => uint256) public againstVotes;

    /// @notice Total ABSTAIN votes per proposal
    mapping(uint256 => uint256) public abstainVotes;

    /// @notice Emitted when a vote is cast
    /// @param proposalId ID of the proposal
    /// @param voter Address of the voter
    /// @param voteType Type of vote cast
    /// @param votingPower Voting power used
    event VoteCast(
        uint256 indexed proposalId,
        address indexed voter,
        VoteType voteType,
        uint256 votingPower
    );

    /// @notice Initializes the Voting contract
    /// @param treasuryAddress Address of the DAO Treasury
    /// @param governanceAddress Address of the Governance contract
    constructor(address treasuryAddress, address governanceAddress) {
        treasury = IDAOTreasury(treasuryAddress);
        governance = IGovernance(governanceAddress);
    }

    /// @notice Casts a weighted vote on a proposal
    /// @dev Each address can vote only once per proposal
    /// @param proposalId ID of the proposal
    /// @param voteType Type of vote (FOR, AGAINST, ABSTAIN)
    function castVote(uint256 proposalId, VoteType voteType) external {
        require(governance.isVotingActive(proposalId), "Voting not active");
        require(!hasVoted[proposalId][msg.sender], "Already voted");

        uint256 votingPower = treasury.getVotingPower(msg.sender);
        require(votingPower > 0, "No voting power");

        hasVoted[proposalId][msg.sender] = true;

        if (voteType == VoteType.FOR) {
            forVotes[proposalId] += votingPower;
        } else if (voteType == VoteType.AGAINST) {
            againstVotes[proposalId] += votingPower;
        } else {
            abstainVotes[proposalId] += votingPower;
        }

        emit VoteCast(proposalId, msg.sender, voteType, votingPower);
    }

    /// @notice Returns vote totals for a proposal
    /// @param proposalId ID of the proposal
    /// @return forV Total FOR votes
    /// @return againstV Total AGAINST votes
    /// @return abstainV Total ABSTAIN votes
    function getVoteTotals(uint256 proposalId)
        external
        view
        returns (uint256 forV, uint256 againstV, uint256 abstainV)
    {
        return (
            forVotes[proposalId],
            againstVotes[proposalId],
            abstainVotes[proposalId]
        );
    }
}
