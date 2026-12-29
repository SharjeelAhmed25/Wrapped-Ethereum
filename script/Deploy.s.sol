// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {WETH} from "../src/WETH.sol";

contract Deploy is Script {
    function run() external returns (WETH weth) {
        vm.startBroadcast();
        weth = new WETH();
        vm.stopBroadcast();
        console.log("WETH deployed at:", address(weth));
    }
}
