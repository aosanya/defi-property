#!/usr/bin/env node
/**
 * reconcile-chain-ids.js
 *
 * Backfills `onChainPropertyId` and `onChainTxHash` for any MongoDB property
 * documents that are missing them — either because the server crashed between
 * the transaction mining and the Mongo write-back, or because the chain was
 * unavailable at listing time.
 *
 * Usage:
 *   npm run reconcile
 *   node server/scripts/reconcile-chain-ids.js
 *
 * Required environment variables (via .env or shell):
 *   MONGODB_URI               – MongoDB connection string
 *   RPC_URL                   – JSON-RPC endpoint (Hardhat / Infura / Alchemy)
 *   REGISTRY_CONTRACT_ADDRESS – Deployed PropertyRegistry address
 *
 * Design (ARCH-BC-005 — Option C):
 *   1. Query MongoDB for all property docs where onChainPropertyId is null.
 *   2. Fetch all PropertyRegistered events from block 0 → build mongoId → propertyId map.
 *   3. For each unanchored doc, look up its _id in the map and write back.
 *   The script is idempotent — safe to run any number of times.
 */
"use strict";

require("dotenv").config();

const mongoose = require("mongoose");
const config = require("../config/config");
const Property = require("../models/property");
const { buildOnChainIndex } = require("../providers/registry.provider");

async function main() {
  // ── Guard ──────────────────────────────────────────────────────────────────
  if (!config.registryContractAddress) {
    console.warn(
      "[reconcile] REGISTRY_CONTRACT_ADDRESS is not set — nothing to do.",
    );
    process.exit(0);
  }

  // ── 1. Connect to MongoDB ──────────────────────────────────────────────────
  await mongoose.connect(config.localDB);
  console.log("[reconcile] Connected to MongoDB:", config.localDB);

  // ── 2. Find unanchored documents ───────────────────────────────────────────
  const unanchored = await Property.find({ onChainPropertyId: null })
    .select("_id")
    .lean();

  if (unanchored.length === 0) {
    console.log(
      "[reconcile] All property documents are already anchored. Nothing to do.",
    );
    await mongoose.disconnect();
    return;
  }

  console.log(`[reconcile] ${unanchored.length} unanchored document(s) found.`);

  // ── 3. Build the on-chain event index ──────────────────────────────────────
  console.log("[reconcile] Querying PropertyRegistered events from block 0…");
  const index = await buildOnChainIndex(0);
  console.log(
    `[reconcile] ${Object.keys(index).length} PropertyRegistered event(s) found on chain.`,
  );

  // ── 4. Backfill ────────────────────────────────────────────────────────────
  let backfilled = 0;
  let missing = 0;

  for (const doc of unanchored) {
    const mongoId = doc._id.toString(); // 24-char hex ObjectId
    const entry = index[mongoId];

    if (entry) {
      await Property.findByIdAndUpdate(doc._id, {
        onChainPropertyId: entry.propertyId,
        onChainTxHash: entry.txHash,
      });
      console.log(
        `[reconcile]   ✓ ${mongoId}  →  onChainPropertyId=${entry.propertyId}  (tx ${entry.txHash})`,
      );
      backfilled++;
    } else {
      console.log(
        `[reconcile]   ✗ ${mongoId}  — no matching on-chain event (not yet registered)`,
      );
      missing++;
    }
  }

  // ── Summary ────────────────────────────────────────────────────────────────
  console.log(
    `\n[reconcile] Done.  Backfilled: ${backfilled}   Still unanchored: ${missing}`,
  );
  if (missing > 0) {
    console.log(
      "[reconcile] Unanchored docs were never sent to the chain. They will be",
    );
    console.log(
      "[reconcile] registered automatically on the next POST /property/new call,",
    );
    console.log(
      "[reconcile] or re-run this script after manually registering them.",
    );
  }

  await mongoose.disconnect();
}

main().catch((err) => {
  console.error("[reconcile] Fatal:", err.message);
  process.exit(1);
});
