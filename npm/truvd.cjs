#!/usr/bin/env node
const { spawn } = require("node:child_process");
const path = require("node:path");
const { version, optionalDependencies } = require("./package.json");

const name = `truvd-${process.platform}-${process.arch}`;
if (!Object.hasOwn(optionalDependencies, name)) {
  console.error(`Truvd does not support ${process.platform}/${process.arch}. See https://truvd.com/docs/install/`);
  process.exit(1);
}

let manifest;
try {
  manifest = require.resolve(`${name}/package.json`);
  if (require(manifest).version !== version) throw new Error("Version mismatch");
} catch {
  console.error(`Missing ${name}@${version}. Reinstall truvd with optional dependencies enabled (--include=optional).`);
  process.exit(1);
}

const binary = process.platform === "win32" ? "truvd.exe" : "truvd";
const child = spawn(path.join(path.dirname(manifest), binary), process.argv.slice(2), { stdio: "inherit" });
child.on("error", (err) => {
  console.error(`Could not start Truvd: ${err.message}`);
  process.exitCode = 1;
});
const signals = ["SIGINT", "SIGTERM", "SIGHUP"];
for (const signal of signals) process.on(signal, () => child.kill(signal));
child.on("exit", (code, signal) => {
  if (signal) {
    process.removeAllListeners(signal);
    process.kill(process.pid, signal);
  } else {
    process.exitCode = code;
  }
});
