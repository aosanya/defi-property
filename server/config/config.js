module.exports = {
  secretKey: process.env.JWT_SECRET || "change-this-secret-in-production",
  localDB: process.env.MONGODB_URI || "mongodb://localhost/realestatedb",

  // ── PropertyRegistry.sol integration (ARCH-BC-005) ─────────────────────────
  // Set these after deploying PropertyRegistry to a network.
  // Leave REGISTRY_CONTRACT_ADDRESS unset to skip on-chain registration entirely
  // (safe for local dev without a running chain).
  rpcUrl: process.env.RPC_URL || "http://127.0.0.1:8545",
  registryContractAddress: process.env.REGISTRY_CONTRACT_ADDRESS || null,
  registryPrivateKey: process.env.REGISTRY_PRIVATE_KEY || null,
};
