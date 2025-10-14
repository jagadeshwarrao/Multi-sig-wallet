import { expect } from "chai";
import { ethers } from "hardhat";
import { Signer } from "ethers";

describe("MultiSigWallet", function () {
  let multisig: Contract;
  let owners: any[];
  let addr1: Signer;
  let addr2: Signer;

  let addr3, addr4: any;
  
  beforeEach(async function () {
    [addr1, addr2, addr3, addr4] = await ethers.getSigners();
    [addr1, addr2] = await ethers.getSigners();

    owners = [await addr1.getAddress(), await addr2.getAddress()];

    const MultiSig = await ethers.getContractFactory("MultiSigWallet");
    multisig = await MultiSig.deploy(owners, 2);
    await multisig.deployed();
  });

  it("accepts deposits", async function() {
    await addr1.sendTransaction({ to: multisig.address, value: ethers.parseEther("1")});
    const bal = await ethers.provider.getBalance(multisig.address);
    expect(bal).to.equal(ethers.parseEther("1"));
});

  it("submits, confirms, executes tx", async function() {
    // submit a tx to send 0.5 ETH to addr4
    const tx = await multisig.connect(addr1).submitTransaction(addr4.address, ethers.parseEther("0.5"), "0x");
    const receipt = await tx.wait();
    const txId = 0;

    // fund the wallet
    await addr1.sendTransaction({ to: multisig.address, value: ethers.parseEther("1.0")});

    // confirm from owner2
    await multisig.connect(addr2).confirmTransaction(txId);

    // execute (any owner can trigger)
    await expect(() => multisig.connect(addr1).executeTransaction(txId)).to.changeEtherBalance(addr4, ethers.parseEther("0.5"));
  });

  it("prevents execution below required confirmations", async function() {
    const txId = (await multisig.connect(addr1).submitTransaction(addr4.address, 0, "0x")).value;
    // Actually value not returned - use id 0
    await addr1.sendTransaction({ to: multisig.address, value: ethers.parseEther("0.1")});
    await expect(multisig.connect(addr1).executeTransaction(0)).to.be.revertedWith("insufficient confirmations");
  });

  it("owner management requires multi-sig", async function() {
    // Build calldata for addOwner(newOwner)
    const iface = new ethers.Interface(["function addOwner(address)"]);
    const data = iface.encodeFunctionData("addOwner", [addr4.address]);

    // submit tx to call wallet itself
    await multisig.connect(addr1).submitTransaction(multisig.address, 0, data);
    await multisig.connect(addr2).confirmTransaction(0);

    // execute: should add owner
    await multisig.connect(addr1).executeTransaction(0);

    expect(await multisig.isOwner(addr4.address)).to.be.true;
  });

});
