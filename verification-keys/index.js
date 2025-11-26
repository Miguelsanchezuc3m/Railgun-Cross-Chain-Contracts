const fs = require("fs");
const artifacts = require("./artifacts");

const cache = [];

function getArtifact(nullifiers, commitments) {
  if (!cache[nullifiers]) {
    cache[nullifiers] = [];
  }

  if (!cache[nullifiers][commitments]) {
    cache[nullifiers][commitments] = {
      vkey: require(`${__dirname}/${nullifiers}x${commitments}/verification_key`),
    };
  }

  return cache[nullifiers][commitments];
}

function getVKey(nullifiers, commitments) {
  if (!cache[nullifiers] || !cache[nullifiers][commitments]) {
    return require(`${__dirname}/${nullifiers}x${commitments}/verification_key`);
  }

  return cache[nullifiers][commitments].vkey;
}

function listArtifacts() {
  return artifacts;
}

module.exports = {
  getArtifact,
  getVKey,
  listArtifacts,
};
