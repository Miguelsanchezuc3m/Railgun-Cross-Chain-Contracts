// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.7;
pragma abicoder v2;

import "@arbitrum/nitro-contracts/src/precompiles/ArbSys.sol";
import "@arbitrum/nitro-contracts/src/libraries/AddressAliasHelper.sol";

import {Commitments} from "../logic/Commitments.sol";
import {SEPOLIA_ETH_CHAIN_ID} from "../logic/Globals.sol";

interface L1Interface{
    function receiveRootFromL2(uint256 _tree_number, bytes32 _root) external;
}

contract BridgeL2 is Commitments{
    // Creates object for ArbSys precompile with its interface
    ArbSys constant arbsys = ArbSys(address(100)); // 0x00...64

    event ChildToParentTxCreated(uint256 indexed withdrawalId);
    
    event SenderAddress(address l1sender);

    address public l1Target;
    address public bridgeOwner;
    bool private initialized;

    constructor() {
        bridgeOwner = msg.sender;
    }

    modifier onlyBridgeOwner() {
        require(msg.sender == bridgeOwner, "Not bridge owner");
        _;
    }

    function initOwner() public {
        require(!initialized);
        bridgeOwner = msg.sender;
        initialized = true;
    }

    // Function called by L1 contract
    function receiveRootFromL1(uint256 _tree_number, bytes32 _root) external{
        require(
            msg.sender == AddressAliasHelper.applyL1ToL2Alias(l1Target),
            "Not L1 contract"
        );
        Commitments.rootHistory[SEPOLIA_ETH_CHAIN_ID][_tree_number][_root] = true;
        emit SenderAddress(msg.sender);
    }

    function sendRootToL1(uint256 _tree_number, bytes32 _root) public returns (uint256){
        bytes memory data = abi.encodeWithSelector(L1Interface.receiveRootFromL2.selector, _tree_number, _root);
        uint256 withdrawalId = arbsys.sendTxToL1(l1Target, data);
        emit ChildToParentTxCreated(withdrawalId);
        return withdrawalId;
    }

    // On a real environment, these functions should only be able to be executed by the contract's owner
    function changeL1Address(address _addr) public onlyBridgeOwner{
        l1Target = _addr;
    }
}