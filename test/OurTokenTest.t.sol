// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.18;

import {Test, console} from "forge-std/Test.sol";
import {OurToken} from "../src/OurToken.sol";

contract OurTokenTest is Test {
    OurToken public token;

    address public owner = makeAddr("owner");
    address public alice = makeAddr("alice");
    address public bob = makeAddr("bob");

    uint256 public constant INITIAL_SUPPLY = 1_000_000 ether;

    function setUp() public {
        vm.prank(owner);
        token = new OurToken(INITIAL_SUPPLY);
    }

    // ─────────────────────────────────────────────
    //  Deployment
    // ─────────────────────────────────────────────

    function test_Name() public view {
        assertEq(token.name(), "OurToken");
    }

    function test_Symbol() public view {
        assertEq(token.symbol(), "OT");
    }

    function test_Decimals() public view {
        assertEq(token.decimals(), 18);
    }

    function test_TotalSupplyEqualsInitialSupply() public view {
        assertEq(token.totalSupply(), INITIAL_SUPPLY);
    }

    function test_OwnerReceivesEntireInitialSupply() public view {
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY);
    }

    function test_NonOwnerStartsWithZeroBalance() public view {
        assertEq(token.balanceOf(alice), 0);
    }

    function test_ZeroInitialSupplyIsAllowed() public {
        vm.prank(owner);
        OurToken zeroToken = new OurToken(0);
        assertEq(zeroToken.totalSupply(), 0);
        assertEq(zeroToken.balanceOf(owner), 0);
    }

    // ─────────────────────────────────────────────
    //  Transfer
    // ─────────────────────────────────────────────

    function test_TransferSucceeds() public {
        uint256 amount = 100 ether;
        vm.prank(owner);
        bool ok = token.transfer(alice, amount);

        assertTrue(ok);
        assertEq(token.balanceOf(alice), amount);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY - amount);
    }

    function test_TransferZeroAmount() public {
        vm.prank(owner);
        bool ok = token.transfer(alice, 0);

        assertTrue(ok);
        assertEq(token.balanceOf(alice), 0);
    }

    function test_TransferFullBalance() public {
        vm.prank(owner);
        token.transfer(alice, INITIAL_SUPPLY);

        assertEq(token.balanceOf(owner), 0);
        assertEq(token.balanceOf(alice), INITIAL_SUPPLY);
    }

    function test_TransferBetweenNonOwners() public {
        uint256 amount = 500 ether;
        vm.prank(owner);
        token.transfer(alice, amount);

        vm.prank(alice);
        token.transfer(bob, 200 ether);

        assertEq(token.balanceOf(alice), 300 ether);
        assertEq(token.balanceOf(bob), 200 ether);
    }

    function test_TransferToSelf() public {
        vm.prank(owner);
        token.transfer(owner, 100 ether);

        assertEq(token.balanceOf(owner), INITIAL_SUPPLY);
    }

    function test_TransferRevertsOnInsufficientBalance() public {
        uint256 tooMuch = INITIAL_SUPPLY + 1;
        vm.prank(owner);
        vm.expectRevert();
        token.transfer(alice, tooMuch);
    }

    function test_TransferRevertsFromZeroAddress() public {
        vm.prank(address(0));
        vm.expectRevert();
        token.transfer(alice, 1 ether);
    }

    function test_TransferRevertsToZeroAddress() public {
        vm.prank(owner);
        vm.expectRevert();
        token.transfer(address(0), 1 ether);
    }

    function test_TransferEmitsEvent() public {
        uint256 amount = 50 ether;
        vm.prank(owner);
        vm.expectEmit(true, true, false, true);
        emit Transfer(owner, alice, amount);
        token.transfer(alice, amount);
    }

    // ─────────────────────────────────────────────
    //  Approve & Allowance
    // ─────────────────────────────────────────────

    function test_ApproveSucceeds() public {
        uint256 amount = 500 ether;
        vm.prank(owner);
        bool ok = token.approve(alice, amount);

        assertTrue(ok);
        assertEq(token.allowance(owner, alice), amount);
    }

    function test_ApproveZeroAmount() public {
        vm.prank(owner);
        token.approve(alice, 500 ether);

        vm.prank(owner);
        token.approve(alice, 0);

        assertEq(token.allowance(owner, alice), 0);
    }

    function test_ApproveOverwritesPreviousAllowance() public {
        vm.prank(owner);
        token.approve(alice, 100 ether);

        vm.prank(owner);
        token.approve(alice, 999 ether);

        assertEq(token.allowance(owner, alice), 999 ether);
    }

    function test_ApproveRevertsFromZeroAddress() public {
        vm.prank(address(0));
        vm.expectRevert();
        token.approve(alice, 1 ether);
    }

    function test_ApproveRevertsToZeroAddress() public {
        vm.prank(owner);
        vm.expectRevert();
        token.approve(address(0), 1 ether);
    }

    function test_ApproveEmitsEvent() public {
        uint256 amount = 200 ether;
        vm.prank(owner);
        vm.expectEmit(true, true, false, true);
        emit Approval(owner, alice, amount);
        token.approve(alice, amount);
    }

    function test_DefaultAllowanceIsZero() public view {
        assertEq(token.allowance(owner, alice), 0);
    }

    // ─────────────────────────────────────────────
    //  TransferFrom
    // ─────────────────────────────────────────────

    function test_TransferFromSucceeds() public {
        uint256 amount = 200 ether;
        vm.prank(owner);
        token.approve(alice, amount);

        vm.prank(alice);
        bool ok = token.transferFrom(owner, bob, amount);

        assertTrue(ok);
        assertEq(token.balanceOf(bob), amount);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY - amount);
        assertEq(token.allowance(owner, alice), 0);
    }

    function test_TransferFromDecreasesAllowance() public {
        uint256 approved = 300 ether;
        uint256 spent = 100 ether;

        vm.prank(owner);
        token.approve(alice, approved);

        vm.prank(alice);
        token.transferFrom(owner, bob, spent);

        assertEq(token.allowance(owner, alice), approved - spent);
    }

    function test_TransferFromRevertsWithoutApproval() public {
        vm.prank(alice);
        vm.expectRevert();
        token.transferFrom(owner, bob, 1 ether);
    }

    function test_TransferFromRevertsWhenExceedingAllowance() public {
        vm.prank(owner);
        token.approve(alice, 50 ether);

        vm.prank(alice);
        vm.expectRevert();
        token.transferFrom(owner, bob, 51 ether);
    }

    function test_TransferFromRevertsOnInsufficientBalance() public {
        // Alice gets approved for more than owner actually has
        vm.prank(owner);
        token.approve(alice, type(uint256).max);

        // Drain owner first
        vm.prank(owner);
        token.transfer(bob, INITIAL_SUPPLY);

        vm.prank(alice);
        vm.expectRevert();
        token.transferFrom(owner, bob, 1 ether);
    }

    function test_TransferFromRevertsToZeroAddress() public {
        vm.prank(owner);
        token.approve(alice, 100 ether);

        vm.prank(alice);
        vm.expectRevert();
        token.transferFrom(owner, address(0), 100 ether);
    }

    function test_TransferFromEmitsTransferEvent() public {
        uint256 amount = 75 ether;
        vm.prank(owner);
        token.approve(alice, amount);

        vm.prank(alice);
        vm.expectEmit(true, true, false, true);
        emit Transfer(owner, bob, amount);
        token.transferFrom(owner, bob, amount);
    }

    // ─────────────────────────────────────────────
    //  Max Allowance (infinite approval pattern)
    // ─────────────────────────────────────────────

    function test_MaxAllowanceDoesNotDecreaseOnTransferFrom() public {
        vm.prank(owner);
        token.approve(alice, type(uint256).max);

        vm.prank(alice);
        token.transferFrom(owner, bob, 100 ether);

        // OpenZeppelin's ERC20 keeps max allowance as-is
        assertEq(token.allowance(owner, alice), type(uint256).max);
    }

    // ─────────────────────────────────────────────
    //  Fuzz Tests
    // ─────────────────────────────────────────────

    function testFuzz_Transfer(uint256 amount) public {
        amount = bound(amount, 0, INITIAL_SUPPLY);

        vm.prank(owner);
        token.transfer(alice, amount);

        assertEq(token.balanceOf(alice), amount);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY - amount);
    }

    function testFuzz_Approve(uint256 amount) public {
        vm.prank(owner);
        token.approve(alice, amount);

        assertEq(token.allowance(owner, alice), amount);
    }

    function testFuzz_TransferFrom(uint256 approved, uint256 spent) public {
        approved = bound(approved, 0, INITIAL_SUPPLY);
        spent = bound(spent, 0, approved);

        vm.prank(owner);
        token.approve(alice, approved);

        vm.prank(alice);
        token.transferFrom(owner, bob, spent);

        assertEq(token.balanceOf(bob), spent);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY - spent);

        // If approved was max, allowance stays max; otherwise it decreases
        if (approved == type(uint256).max) {
            assertEq(token.allowance(owner, alice), type(uint256).max);
        } else {
            assertEq(token.allowance(owner, alice), approved - spent);
        }
    }

    function testFuzz_InitialSupply(uint256 supply) public {
        vm.prank(owner);
        OurToken t = new OurToken(supply);

        assertEq(t.totalSupply(), supply);
        assertEq(t.balanceOf(owner), supply);
    }

    // ─────────────────────────────────────────────
    //  Total Supply Invariant
    // ─────────────────────────────────────────────

    function test_TotalSupplyUnchangedAfterTransfers() public {
        vm.startPrank(owner);
        token.transfer(alice, 100 ether);
        token.transfer(bob, 200 ether);
        vm.stopPrank();

        vm.prank(alice);
        token.transfer(bob, 50 ether);

        assertEq(token.totalSupply(), INITIAL_SUPPLY);
    }

    // ─────────────────────────────────────────────
    //  Event declarations (needed for vm.expectEmit)
    // ─────────────────────────────────────────────

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
}
