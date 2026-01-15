// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/// @title Governance Interface
/// @notice Interface used by Timelock to trigger proposal execution
interface IGovernance {
    /// @notice Executes a queued proposal
    /// @param proposalId ID of the proposal
    function executeProposal(uint256 proposalId) external;
}

/// @title Timelock Controller
/// @author Project Author
/// @notice Enforces execution delays for approved DAO proposals
/// @dev Acts as the only executor allowed to trigger proposal execution
contract TimelockController {
    /// @notice Structure representing a timelocked proposal
    struct Timelock {
        uint256 proposalId;
        uint256 executeAfter;
        bool executed;
        bool canceled;
    }

    /// @notice Mapping of proposal ID to timelock data
    mapping(uint256 => Timelock) public timelocks;

    /// @notice Emitted when a proposal is queued in the timelock
    /// @param proposalId ID of the proposal
    /// @param executeAfter Timestamp when execution becomes possible
    event ProposalQueued(uint256 indexed proposalId, uint256 executeAfter);

    /// @notice Emitted when a queued proposal is canceled
    /// @param proposalId ID of the proposal
    event ProposalCanceled(uint256 indexed proposalId);

    /// @notice Emitted when a proposal is executed
    /// @param proposalId ID of the proposal
    event ProposalExecuted(uint256 indexed proposalId);

    /// @notice Queues an approved proposal with a delay based on proposal type
    /// @param proposalId ID of the proposal
    /// @param proposalType Type of proposal (0 = HIGH_CONVICTION, 1 = EXPERIMENTAL, 2 = OPERATIONAL)
    function queueProposal(
        uint256 proposalId,
        uint8 proposalType
    ) external {
        Timelock storage tl = timelocks[proposalId];
        require(tl.executeAfter == 0, "Already queued");

        uint256 delay;

        if (proposalType == 0) {
            delay = 3 days;
        } else if (proposalType == 1) {
            delay = 1 days;
        } else {
            delay = 1 hours;
        }

        uint256 executeAfter = block.timestamp + delay;

        timelocks[proposalId] = Timelock({
            proposalId: proposalId,
            executeAfter: executeAfter,
            executed: false,
            canceled: false
        });

        emit ProposalQueued(proposalId, executeAfter);
    }

    /// @notice Cancels a queued proposal before execution
    /// @dev Cancellation is irreversible
    /// @param proposalId ID of the proposal
    function cancelProposal(uint256 proposalId) external {
        Timelock storage tl = timelocks[proposalId];
        require(tl.executeAfter > 0, "Not queued");
        require(!tl.executed, "Already executed");
        require(!tl.canceled, "Already canceled");

        tl.canceled = true;
        emit ProposalCanceled(proposalId);
    }

    /// @notice Checks whether a proposal is ready for execution
    /// @param proposalId ID of the proposal
    /// @return True if proposal can be executed
    function isReady(uint256 proposalId) external view returns (bool) {
        Timelock memory tl = timelocks[proposalId];
        return (
            tl.executeAfter > 0 &&
            !tl.executed &&
            !tl.canceled &&
            block.timestamp >= tl.executeAfter
        );
    }

    /// @notice Executes a proposal after the timelock delay
    /// @dev Calls Governance contract to perform execution
    /// @param proposalId ID of the proposal
    /// @param governanceContract Address of the Governance contract
    function executeProposal(
        uint256 proposalId,
        address governanceContract
    ) external {
        Timelock storage tl = timelocks[proposalId];

        require(tl.executeAfter > 0, "Not queued");
        require(!tl.executed, "Already executed");
        require(!tl.canceled, "Canceled");
        require(block.timestamp >= tl.executeAfter, "Timelock not expired");

        tl.executed = true;

        IGovernance(governanceContract).executeProposal(proposalId);

        emit ProposalExecuted(proposalId);
    }
}
