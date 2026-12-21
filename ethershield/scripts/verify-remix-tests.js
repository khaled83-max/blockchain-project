/**
 * @title scripts/verify-remix-tests.js
 * @dev Runs the Remix Solidity unit tests (tests/*.sol) outside the Remix IDE.
 *
 * The Remix tests import `remix_tests.sol`, which only exists inside the IDE,
 * so this script compiles each test file against a local Assert shim and then
 * executes every `test*` function on the Hardhat network, honouring the
 * `/// #value:` annotations. That way the Remix suite can be checked from the
 * command line and stays in sync with `test/*.test.js`.
 *
 * Usage: npm run verify:remix
 */
const fs = require("fs");
const path = require("path");
const solc = require("solc");
const { ethers } = require("hardhat");

const ROOT = path.join(__dirname, "..");
const TESTS_DIR = path.join(ROOT, "tests");

const SHIM = `
// SPDX-License-Identifier: MIT
pragma solidity >=0.4.22 <0.9.0;

library Assert {
    event AssertionEvent(bool passed, string message);

    function ok(bool a, string memory message) internal {
        emit AssertionEvent(a, message);
        require(a, message);
    }

    function equal(uint256 a, uint256 b, string memory message) internal {
        emit AssertionEvent(a == b, message);
        require(a == b, message);
    }

    function equal(int256 a, int256 b, string memory message) internal {
        emit AssertionEvent(a == b, message);
        require(a == b, message);
    }

    function equal(address a, address b, string memory message) internal {
        emit AssertionEvent(a == b, message);
        require(a == b, message);
    }

    function equal(bytes32 a, bytes32 b, string memory message) internal {
        emit AssertionEvent(a == b, message);
        require(a == b, message);
    }

    function equal(bool a, bool b, string memory message) internal {
        emit AssertionEvent(a == b, message);
        require(a == b, message);
    }

    function equal(string memory a, string memory b, string memory message) internal {
        emit AssertionEvent(keccak256(bytes(a)) == keccak256(bytes(b)), message);
        require(keccak256(bytes(a)) == keccak256(bytes(b)), message);
    }
}
`;

function compile(file) {
    const source = fs.readFileSync(file, "utf8");
    const input = {
        language: "Solidity",
        sources: { [path.basename(file)]: { content: source } },
        settings: {
            optimizer: { enabled: false, runs: 200 },
            outputSelection: { "*": { "*": ["abi", "evm.bytecode.object"] } },
        },
    };

    const findImports = (importPath) => {
        if (importPath === "remix_tests.sol") return { contents: SHIM };
        // solc normalises "../contracts/x.sol" to "contracts/x.sol", so try the
        // test directory first, then the project root.
        const candidates = [
            path.resolve(path.dirname(file), importPath),
            path.resolve(ROOT, importPath),
        ];
        for (const candidate of candidates) {
            if (fs.existsSync(candidate)) return { contents: fs.readFileSync(candidate, "utf8") };
        }
        return { error: `not found: ${importPath}` };
    };

    const output = JSON.parse(solc.compile(JSON.stringify(input), { import: findImports }));
    const errors = (output.errors || []).filter((e) => e.severity === "error");
    if (errors.length) {
        throw new Error(errors.map((e) => e.formattedMessage).join("\n"));
    }
    return { contracts: output.contracts[path.basename(file)], source };
}

/** Read the `/// #value: X ether` annotation of a function (contiguous NatSpec only). */
function valueFor(source, fnName) {
    const lines = source.split(/\r?\n/);
    const fnLine = lines.findIndex((l) => l.includes(`function ${fnName}(`));
    if (fnLine < 0) return 0n;

    const natspec = [];
    for (let i = fnLine - 1; i >= 0; i--) {
        const trimmed = lines[i].trim();
        if (trimmed.startsWith("///")) {
            natspec.unshift(trimmed);
        } else if (trimmed === "") {
            continue; // allow blank lines between the comment block and the function
        } else {
            break;
        }
    }

    const match = natspec.join(" ").match(/#value:\s*([0-9]+)\s*(ether|wei|gwei)?/);
    if (!match) return 0n;
    return ethers.parseUnits(match[1], match[2] || "wei");
}

async function main() {
    const [signer] = await ethers.getSigners();
    const files = fs.readdirSync(TESTS_DIR).filter((f) => f.endsWith(".sol")).sort();
    let passed = 0;
    let failed = 0;
    const failures = [];

    for (const fileName of files) {
        const full = path.join(TESTS_DIR, fileName);
        console.log(`\n=== ${fileName} ===`);

        let compiled;
        try {
            compiled = compile(full);
        } catch (err) {
            console.log(`  ❌ COMPILE ERROR\n${err.message}`);
            failed++;
            failures.push(`${fileName}: compile error`);
            continue;
        }

        // Pick the contract(s) that expose test* functions
        const suites = Object.entries(compiled.contracts).filter(([, c]) =>
            c.abi.some((item) => item.type === "function" && item.name.startsWith("test"))
        );

        for (const [contractName, artifact] of suites) {
            const factory = new ethers.ContractFactory(artifact.abi, artifact.evm.bytecode.object);
            const suite = await factory.connect(signer).deploy();
            await suite.waitForDeployment();
            console.log(`  [${contractName}] deployed at ${await suite.getAddress()}`);

            if (artifact.abi.some((i) => i.type === "function" && i.name === "beforeAll")) {
                try {
                    await (await suite.beforeAll()).wait();
                } catch (err) {
                    console.log(`    ❌ beforeAll reverted: ${err.shortMessage || err.message}`);
                    failed++;
                    failures.push(`${fileName}::beforeAll`);
                    continue;
                }
            }

            for (const item of artifact.abi) {
                if (item.type !== "function" || !item.name.startsWith("test")) continue;
                const value = valueFor(compiled.source, item.name);
                try {
                    const tx = await suite[item.name]({ value });
                    await tx.wait();
                    console.log(`    ✔ ${item.name}`);
                    passed++;
                } catch (err) {
                    const reason = err.shortMessage || err.reason || err.message;
                    console.log(`    ✘ ${item.name} -> ${reason}`);
                    failed++;
                    failures.push(`${fileName}::${item.name} (${reason})`);
                }
            }
        }
    }

    console.log(`\n---\nRemix test functions: ${passed} passing, ${failed} failing`);
    if (failures.length) {
        console.log("Failures:");
        for (const f of failures) console.log(` - ${f}`);
        process.exitCode = 1;
    }
}

main().catch((err) => {
    console.error(err);
    process.exitCode = 1;
});
