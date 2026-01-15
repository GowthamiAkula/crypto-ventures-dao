// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/// @title DAO Treasury Interface
/// @notice Interface used by Governance to trigger ETH transfers from the treasury
interface IDAOTreasury {
    /// @notice Transfers ETH from treasury to a recipient
    /// @param to Recipient address
    /// @param amount Amount of ETH to transfer
    function transferETH(address payable to, uint256 amount) external;
}

/// @title Voting Interface
/// @notice Interface used by Governance to read voting results
interface IVoting {
    /// @notice Returns total FOR votes for a proposal
    function forVotes(uint256 proposalId) external view returns (uint256);

    /// @notice Returns total AGAINST votes for a proposal
    function againstVotes(uint256 proposalId) external view returns (uint256);

    /// @notice Returns total ABSTAIN votes for a proposal
    function abstainVotes(uint256 proposalId) external view returns (uint256);
}

/// @title DAO Governance Contract
/// @author Project Author
/// @notice Manages proposal creation, voting lifecycle, evaluation, queuing, and execution
/// @dev Integrates with Voting, TimelockController, and DAOTreasury contracts
contract Governance {
    /// @notice Address of the timelock contract
    address public timelock;

    /// @notice Types of proposals supported by the DAO
    enum ProposalType {
        HIGH_CONVICTION,
        EXPERIMENTAL,
        OPERATIONAL
    }

    /// @notice Lifecycle states of a proposal
    enum ProposalState {
        PENDING,
        ACTIVE,
        QUEUED,
        EXECUTED,
        DEFEATED
    }

    /// @notice Structure representing a governance proposal
    struct Proposal {
        uint256 id;
        address proposer;
        ProposalType proposalType;
        string description;
        address payable recipient;
        uint256 amount;
        uint256 startTime;
        uint256 endTime;
        ProposalState state;
    }

    /// @notice Total number of proposals created
    uint256 public proposalCount;

    /// @notice Mapping of proposal ID to proposal details
    mapping(uint256 => Proposal) public proposals;

    /// @notice Address of the DAO treasury contract
    address public treasury;

    /// @notice Emitted when a new proposal is created
    /// @param proposalId Unique proposal identifier
    /// @param proposer Address of the proposal creator
    /// @param proposalType Category of the proposal
    /// @param startTime Voting start time
    /// @param endTime Voting end time
    event ProposalCreated(
        uint256 indexed proposalId,
        address indexed proposer,
        ProposalType proposalType,
        uint256 startTime,
        uint256 endTime
    );

    /// @notice Creates a new governance proposal
    /// @param proposalType Type/category of the proposal
    /// @param description Human-readable proposal description
    /// @param recipient Address to receive ETH if proposal passes
    /// @param amount Amount of ETH requested
    function createProposal(
        ProposalType proposalType,
        string calldata description,
        address payable recipient,
        uint256 amount
    ) external {
        proposalCount++;

        uint256 startTime = block.timestamp;
        uint256 endTime = block.timestamp + 2 days;

        proposals[proposalCount] = Proposal({
            id: proposalCount,
            proposer: msg.sender,
            proposalType: proposalType,
            description: description,
            recipient: recipient,
            amount: amount,
            startTime: startTime,
            endTime: endTime,
            state: ProposalState.PENDING
        });

        emit ProposalCreated(
            proposalCount,
            msg.sender,
            proposalType,
            startTime,
            endTime
        );
    }

    /// @notice Updates proposal state based on current time
    /// @param proposalId ID of the proposal
    function updateProposalState(uint256 proposalId) public {
        Proposal storage proposal = proposals[proposalId];
        require(proposal.id != 0, "Invalid proposal");

        if (
            proposal.state == ProposalState.PENDING &&
            block.timestamp >= proposal.startTime
        ) {
            proposal.state = ProposalState.ACTIVE;
        }

        if (
            proposal.state == ProposalState.ACTIVE &&
            block.timestamp > proposal.endTime
        ) {
            proposal.state = ProposalState.DEFEATED;
        }
    }

    /// @notice Evaluates a proposal based on voting results, quorum, and approval thresholds
    /// @param proposalId ID of the proposal
    /// @param votingContract Address of the Voting contract
    /// @param totalVotingPower Total voting power in the system
    function evaluateProposal(
        uint256 proposalId,
        address votingContract,
        uint256 totalVotingPower
    ) public {
        Proposal storage proposal = proposals[proposalId];
        require(proposal.id != 0, "Invalid proposal");
        require(proposal.state == ProposalState.ACTIVE, "Not active");

        IVoting voting = IVoting(votingContract);

        uint256 forV = voting.forVotes(proposalId);
        uint256 againstV = voting.againstVotes(proposalId);
        uint256 abstainV = voting.abstainVotes(proposalId);

        uint256 participation = forV + againstV + abstainV;
        if (participation == 0) {
            proposal.state = ProposalState.DEFEATED;
            return;
        }

        uint256 quorum;
        uint256 approval;

        if (proposal.proposalType == ProposalType.HIGH_CONVICTION) {
            quorum = 30;
            approval = 60;
        } else if (proposal.proposalType == ProposalType.EXPERIMENTAL) {
            quorum = 20;
            approval = 55;
        } else {
            quorum = 10;
            approval = 50;
        }

        if ((participation * 100) < (totalVotingPower * quorum)) {
            proposal.state = ProposalState.DEFEATED;
            return;
        }

        uint256 forPercentage = (forV * 100) / (forV + againstV);
        if (forPercentage >= approval) {
            proposal.state = ProposalState.QUEUED;
        } else {
            proposal.state = ProposalState.DEFEATED;
        }
    }

    /// @notice Sets the treasury contract address (one-time)
    /// @param treasuryAddress Address of the DAO treasury
    function setTreasury(address treasuryAddress) external {
        require(treasury == address(0), "Treasury already set");
        treasury = treasuryAddress;
    }

    /// @notice Marks a queued proposal as executed (state-only helper)
    /// @param proposalId ID of the proposal
    function markExecuted(uint256 proposalId) external {
        Proposal storage proposal = proposals[proposalId];
        require(proposal.state == ProposalState.QUEUED, "Not queued");
        proposal.state = ProposalState.EXECUTED;
    }

    /// @notice Executes a queued proposal via timelock and transfers ETH
    /// @dev Can only be called by the Timelock contract
    /// @param proposalId ID of the proposal
    function executeProposal(uint256 proposalId) external {
        require(msg.sender == timelock, "Only timelock can execute");

        Proposal storage proposal = proposals[proposalId];
        require(proposal.state == ProposalState.QUEUED, "Not queued");
        require(treasury != address(0), "Treasury not set");

        IDAOTreasury(treasury).transferETH(
            proposal.recipient,
            proposal.amount
        );

        proposal.state = ProposalState.EXECUTED;
    }

    /// @notice Sets the timelock contract address (one-time)
    /// @param timelockAddress Address of the timelock contract
    function setTimelock(address timelockAddress) external {
        require(timelock == address(0), "Timelock already set");
        timelock = timelockAddress;
    }

    /// @notice Returns full proposal details
    /// @param proposalId ID of the proposal
    function getProposal(uint256 proposalId)
        external
        view
        returns (Proposal memory)
    {
        return proposals[proposalId];
    }

    /// @notice Returns the current state of a proposal
    /// @param proposalId ID of the proposal
    function getProposalState(uint256 proposalId)
        external
        view
        returns (ProposalState)
    {
        return proposals[proposalId].state;
    }

    /// @notice Checks whether voting is currently active for a proposal
    /// @param proposalId ID of the proposal
    /// @return True if voting is active, false otherwise
    function isVotingActive(uint256 proposalId)
        external
        view
        returns (bool)
    {
        Proposal memory proposal = proposals[proposalId];
        return (
            proposal.state == ProposalState.ACTIVE &&
            block.timestamp >= proposal.startTime &&
            block.timestamp <= proposal.endTime
        );
    }
}
