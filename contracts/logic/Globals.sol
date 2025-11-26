// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.7;
pragma abicoder v2;

// Constants
uint256 constant SNARK_SCALAR_FIELD = 21888242871839275222246405745257275088548364400416034343698204186575808495617;
// Verification bypass address, can't be address(0) as many burn prevention mechanisms will disallow transfers to 0
// Use 0x000000000000000000000000000000000000dEaD as an alternative known burn address
// https://etherscan.io/address/0x000000000000000000000000000000000000dEaD
address constant VERIFICATION_BYPASS = 0x000000000000000000000000000000000000dEaD;

bytes32 constant ACCEPT_RAILGUN_RESPONSE = keccak256(abi.encodePacked("Accept Railgun Session"));

uint256 constant HARDHAT_CHAIN_ID = 31337;
uint256 constant SEPOLIA_ETH_CHAIN_ID = 11155111;
uint256 constant SEPOLIA_ARB_CHAIN_ID = 421614;

struct ShieldRequest {
  bytes32 preNPK;
  CommitmentPreimage preimage;
  ShieldCiphertext ciphertext;
}


enum TokenType {
  ERC20
}


struct TokenData {
  TokenType tokenType;
  address tokenAddress;
  uint256 tokenSubID;
}

struct CommitmentCiphertext {
  bytes32[5] ciphertext; // Ciphertext order: IV & tag (16 bytes each), encodedMPK (senderMPK XOR receiverMPK), random & amount (16 bytes each), token, shieldingChain + spendingChain
  bytes32 blindedSenderViewingKey;
  bytes32 blindedReceiverViewingKey;
  bytes annotationData; // Only for sender to decrypt
  bytes memo; // Added to note ciphertext for decryption
}

/* New ciphertext structure:
 - C[0]: IV (16 bytes) + Tag (16 bytes) of encrypted random + chains
 - C[1]: random (16 bytes) + mintingChain (8 bytes) + spendingChain (8 bytes)
 - C[2]: 0x00...0 (16 bytes) + IV of encrypted receiverVPK (16 bytes)
 - C[3]: receiverVPK (32 bytes)
*/
struct ShieldCiphertext {
  bytes32[4] encryptedBundle; // IV shared (16 bytes), tag (16 bytes), random (16 bytes), IV sender (16 bytes), receiver viewing public key (32 bytes)
  bytes32 shieldKey; // Public key to generate shared key from
}

enum UnshieldType {
  NONE,
  NORMAL,
  REDIRECT
}

/*
  - treeNumbers[0]: Tree number of L1 Root
  - treeNumbers[1]: Tree number of L2 Root
*/
struct BoundParams {
  uint16[2] treeNumbers;
  uint72 minGasPrice; // Only for type 0 transactions
  UnshieldType unshield;
  uint64 chainID;
  address adaptContract;
  bytes32 adaptParams;
  // For unshields do not include an element in ciphertext array
  // Ciphertext array length = commitments - unshields
  CommitmentCiphertext[] commitmentCiphertext;
}

/*
  - merkleRoot[0]: L1 Root
  - merkleRoot[1]: L2 Root 
*/
struct Transaction {
  SnarkProof proof;
  bytes32[2] merkleRoot;
  bytes32[] nullifiers;
  bytes32[] commitments;
  BoundParams boundParams;
  UnshieldPreimage unshieldPreimage;
}

/* NOTE: Commitments are calculated as cm = H(CommitmentPreimage | chain) */
struct CommitmentPreimage {
  bytes32 npk; // Poseidon(preNPK | mintingChain), preNPK = Poseidon(mpk | random | spendingChain)
  TokenData token; // Token field
  uint120 value; // Note value
}

/* For unshields, the preNPK must be the public address of the recipient. 
In regular Railgun, they use the NPK for this. However, since we now check in the circuit
that npk = H(preNPK | shieldingChain), we now have to encode the public address in the preNPK.
*/
struct UnshieldPreimage {
  bytes32 preNPK;
  TokenData token;
  uint120 value;
}

struct G1Point {
  uint256 x;
  uint256 y;
}

// Encoding of field elements is: X[0] * z + X[1]
struct G2Point {
  uint256[2] x;
  uint256[2] y;
}

struct VerifyingKey {
  string artifactsIPFSHash;
  G1Point alpha1;
  G2Point beta2;
  G2Point gamma2;
  G2Point delta2;
  G1Point[] ic;
}

struct SnarkProof {
  G1Point a;
  G2Point b;
  G1Point c;
}