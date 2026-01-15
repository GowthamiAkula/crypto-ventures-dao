const { ethers } = require("hardhat");

async function main() {
  const [deployer] = await ethers.getSigners();
  console.log("Deploying contracts with:", deployer.address);

  // 1. Deploy Treasury
  const Treasury = await ethers.getContractFactory("DAOTreasury");
  const treasury = await Treasury.deploy();
  await treasury.waitForDeployment();
  console.log("Treasury deployed to:", await treasury.getAddress());

  // 2. Deploy Governance
  const Governance = await ethers.getContractFactory("Governance");
  const governance = await Governance.deploy();
  await governance.waitForDeployment();
  console.log("Governance deployed to:", await governance.getAddress());

  // 3. Deploy Voting
  const Voting = await ethers.getContractFactory("Voting");
  const voting = await Voting.deploy(
    await treasury.getAddress(),
    await governance.getAddress()
  );
  await voting.waitForDeployment();
  console.log("Voting deployed to:", await voting.getAddress());

  // 4. Deploy Timelock
  const Timelock = await ethers.getContractFactory("TimelockController");
  const timelock = await Timelock.deploy();
  await timelock.waitForDeployment();
  console.log("Timelock deployed to:", await timelock.getAddress());

  // 5. Wire contracts
  await governance.setTreasury(await treasury.getAddress());
  await governance.setTimelock(await timelock.getAddress());

  console.log("Contracts wired successfully");
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
