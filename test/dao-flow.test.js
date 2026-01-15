const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("DAO End-to-End Flow", function () {
  let treasury, governance, voting, timelock;
  let owner, member;

  beforeEach(async function () {
    [owner, member] = await ethers.getSigners();

    // Deploy Treasury
    const Treasury = await ethers.getContractFactory("DAOTreasury");
    treasury = await Treasury.deploy();
    await treasury.waitForDeployment();

    // Deploy Governance
    const Governance = await ethers.getContractFactory("Governance");
    governance = await Governance.deploy();
    await governance.waitForDeployment();

    // Deploy Voting
    const Voting = await ethers.getContractFactory("Voting");
    voting = await Voting.deploy(
      await treasury.getAddress(),
      await governance.getAddress()
    );
    await voting.waitForDeployment();

    // Deploy Timelock
    const Timelock = await ethers.getContractFactory("TimelockController");
    timelock = await Timelock.deploy();
    await timelock.waitForDeployment();

    // Wire
    await governance.setTreasury(await treasury.getAddress());
    await governance.setTimelock(await timelock.getAddress());
  });

  it("should allow deposit, proposal, vote, and execution", async function () {
    // 1. Deposit ETH
    await treasury.connect(member).deposit({ value: ethers.parseEther("4") });
    const power = await treasury.getVotingPower(member.address);
    expect(power).to.be.gt(0);

    // 2. Create proposal
    await governance.connect(member).createProposal(
      2, // OPERATIONAL
      "Send ETH",
      member.address,
      ethers.parseEther("1")
    );

    // 3. Activate proposal
    await governance.updateProposalState(1);

    // 4. Vote
    await voting.connect(member).castVote(1, 0); // FOR

    // Fast forward time (2 days)
    await ethers.provider.send("evm_increaseTime", [2 * 24 * 60 * 60]);
    await ethers.provider.send("evm_mine");

    // 5. Evaluate proposal
    const totalPower = await treasury.getVotingPower(member.address);
    await governance.evaluateProposal(1, await voting.getAddress(), totalPower);

    // 6. Queue proposal
    await timelock.queueProposal(1, 2); // OPERATIONAL

    // Fast forward timelock (1 hour)
    await ethers.provider.send("evm_increaseTime", [3600]);
    await ethers.provider.send("evm_mine");

    // 7. Execute
    await timelock.executeProposal(1, await governance.getAddress());

    const state = await governance.getProposalState(1);
    expect(state).to.equal(3); // EXECUTED
  });
});
