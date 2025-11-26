// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.7;
pragma abicoder v2;

import "@arbitrum/nitro-contracts/src/bridge/Inbox.sol";
import "@arbitrum/nitro-contracts/src/bridge/Outbox.sol";
import {Commitments} from "./Commitments.sol";
import {SEPOLIA_ETH_CHAIN_ID, SEPOLIA_ARB_CHAIN_ID} from "../logic/Globals.sol";

interface L2Interface{
    function receiveRootFromL1(uint256 _tree_number, bytes32 _root) external;
}

contract BridgeL1 is Commitments{

    address public l2Target;
    address public inbox;

    address public bridgeOwner;
    bool private initialized;

    event RetryableTicketCreated(uint256 indexed ticketId);

    constructor() {
        bridgeOwner = msg.sender;
    }

    function initOwner() public {
        require(!initialized);
        bridgeOwner = msg.sender;
        initialized = true;
    }

    modifier onlyBridgeOwner() {
        require(msg.sender == bridgeOwner, "Not bridge owner");
        _;
    }

    // Receives root from L2 contract
    // Only L2 contract should be able to execute this function
    function receiveRootFromL2(uint256 _tree_number, bytes32 _root) external{

        // First, check that the Bridge and allowed L2 contract are the ones calling the function

        // 1. Calls bridge method from Inbox, returns the Bridge contract object
        IBridge bridge = IInbox(inbox).bridge();
        require(msg.sender == address(bridge), "Not bridge");

        // 1. Returns outbox address with the activeOutbox() method from the Bridge
        // 2. Creates an object representing the Outbox contract using its interface and address
        // 3. Gets L2 sender address with the Outbox contract method l2ToL1Sender()
        IOutbox outbox = IOutbox(bridge.activeOutbox());
        address l2Sender = outbox.l2ToL1Sender();
        require(l2Sender == l2Target, "Not L2 contract");

        // Write root
        Commitments.rootHistory[SEPOLIA_ARB_CHAIN_ID][_tree_number][_root] = true;
    }

    // Sends root to L2 contract
    function sendRootToL2(
        uint256 _tree_number,
        bytes32 _root,
        uint256 maxSubmissionCost,
        uint256 gasLimit,
        uint256 maxFeePerGas
    ) public payable returns (uint256){
        // Check that root exists in rootHistory
        require(Commitments.rootHistory[SEPOLIA_ETH_CHAIN_ID][_tree_number][_root] == true, "Root not found");
        
        // Encodes function to execute in L2 and creates ticket
        bytes memory data = abi.encodeWithSelector(L2Interface.receiveRootFromL1.selector, _tree_number, _root);
        uint256 ticketID = IInbox(inbox).createRetryableTicket{value: msg.value}(
            l2Target,
            0,
            maxSubmissionCost,
            msg.sender,
            msg.sender,
            gasLimit,
            maxFeePerGas,
            data
        );
    
        emit RetryableTicketCreated(ticketID);
        return ticketID;
    }

    // On a real environment, these functions should only be able to be executed by the contract's owner
    function changeL2Address(address _addr) public onlyBridgeOwner{
        l2Target = _addr;
    }

    function changeInboxAddress(address _addr) public onlyBridgeOwner{
        inbox = _addr;
    }

}