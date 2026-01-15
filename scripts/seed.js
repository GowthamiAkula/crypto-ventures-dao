const { ethers } = require("hardhat");

async function main() {
  const [deployer, member] = await ethers.getSigners();

  console.log("Seeding DAO state...");
  console.log("Member address:", member.address);

  // Addresses printed from deploy.js output
  // Replace these AFTER deployment
  const TREASURY_ADDRESS = "0x0165878A594ca255338adfa4d48449f69242Eb8F";
const GOVERNANCE_ADDRESS = "0xa513E6E4b8f2a923D98304ec87F64353C4D5C853";
const VOTING_ADDRESS = "0x2279B7A0a67DB372996a5FaB50D91eAA73d2eBe6";


  const treasury = await ethers.getContractAt(
    "DAOTreasury",
    TREASURY_ADDRESS
  );

  const governance = await ethers.getContractAt(
    "Governance",
    GOVERNANCE_ADDRESS
  );

  const voting = await ethers.getContractAt(
    "Voting",
    VOTING_ADDRESS
  );

  // 1. Deposit ETH
  await treasury.connect(member).deposit({
    value: ethers.parseEther("3"),
  });
  console.log("✔ Member deposited ETH");

  // 2. Create proposal
  await governance.connect(member).createProposal(
    2, // OPERATIONAL
    "Seed proposal: transfer ETH",
    member.address,
    ethers.parseEther("1")
  );
  console.log("✔ Proposal created");

  // 3. Activate proposal
  await governance.updateProposalState(1);
  console.log("✔ Proposal activated");

  // 4. Vote
  await voting.connect(member).castVote(1, 0); // FOR
  console.log("✔ Vote cast");

  console.log("DAO state seeded successfully");
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
