import { ethers } from "hardhat";

async function main() {
  const [deployer] = await ethers.getSigners();
  const owners = [deployer.address]; // add more addresses if needed
  const required = 1;

  const MultiSig = await ethers.getContractFactory("MultiSigWallet");
  const multisig = await MultiSig.deploy(owners, required);
  await multisig.deployed();

  console.log("Multisig deployed to:", multisig.address);
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
