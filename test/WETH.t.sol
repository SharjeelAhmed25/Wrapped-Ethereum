// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {WETH} from "../src/WETH.sol";

contract WETHTest is Test {
    WETH internal weth;
    address internal alice = makeAddr("alice");
    address internal bob = makeAddr("bob");

    event Deposit(address indexed account, uint256 amount);
    event Withdrawal(address indexed account, uint256 amount);
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    function setUp() public {
        weth = new WETH();
        vm.deal(alice, 100 ether);
        vm.deal(bob, 100 ether);
    }

    function test_Metadata() public view {
        assertEq(weth.name(), "Wrapped Ether");
        assertEq(weth.symbol(), "WETH");
        assertEq(weth.decimals(), 18);
        assertEq(weth.totalSupply(), 0);
    }

    function test_DepositMintsOneToOne() public {
        vm.prank(alice);
        weth.deposit{value: 5 ether}();

        assertEq(weth.balanceOf(alice), 5 ether);
        assertEq(weth.totalSupply(), 5 ether);
        assertEq(address(weth).balance, 5 ether);
        assertEq(alice.balance, 95 ether);
    }

    function test_DepositEmitsEvents() public {
        vm.expectEmit(true, false, false, true, address(weth));
        emit Deposit(alice, 2 ether);
        vm.expectEmit(true, true, false, true, address(weth));
        emit Transfer(address(0), alice, 2 ether);

        vm.prank(alice);
        weth.deposit{value: 2 ether}();
    }

    function test_DepositZeroReverts() public {
        vm.prank(alice);
        vm.expectRevert(WETH.ZeroAmount.selector);
        weth.deposit{value: 0}();
    }

    function test_ReceiveAndFallbackDeposit() public {
        // Plain ETH transfer hits receive().
        vm.prank(alice);
        (bool ok,) = address(weth).call{value: 3 ether}("");
        assertTrue(ok);
        assertEq(weth.balanceOf(alice), 3 ether);

        // Call with unknown calldata hits fallback().
        vm.prank(alice);
        (bool ok2,) = address(weth).call{value: 1 ether}(hex"deadbeef");
        assertTrue(ok2);
        assertEq(weth.balanceOf(alice), 4 ether);
        assertEq(weth.totalSupply(), 4 ether);
    }

    function test_WithdrawBurnsAndReturnsEth() public {
        vm.startPrank(alice);
        weth.deposit{value: 5 ether}();

        vm.expectEmit(true, false, false, true, address(weth));
        emit Withdrawal(alice, 2 ether);
        vm.expectEmit(true, true, false, true, address(weth));
        emit Transfer(alice, address(0), 2 ether);
        weth.withdraw(2 ether);
        vm.stopPrank();

        assertEq(weth.balanceOf(alice), 3 ether);
        assertEq(weth.totalSupply(), 3 ether);
        assertEq(address(weth).balance, 3 ether);
        assertEq(alice.balance, 97 ether);
    }

    function test_WithdrawZeroReverts() public {
        vm.prank(alice);
        vm.expectRevert(WETH.ZeroAmount.selector);
        weth.withdraw(0);
    }

    function test_WithdrawMoreThanBalanceReverts() public {
        vm.startPrank(alice);
        weth.deposit{value: 1 ether}();
        vm.expectRevert(
            abi.encodeWithSelector(WETH.InsufficientBalance.selector, 1 ether, 2 ether)
        );
        weth.withdraw(2 ether);
        vm.stopPrank();
    }

    function test_Transfer() public {
        vm.startPrank(alice);
        weth.deposit{value: 4 ether}();
        vm.expectEmit(true, true, false, true, address(weth));
        emit Transfer(alice, bob, 1.5 ether);
        assertTrue(weth.transfer(bob, 1.5 ether));
        vm.stopPrank();

        assertEq(weth.balanceOf(alice), 2.5 ether);
        assertEq(weth.balanceOf(bob), 1.5 ether);
    }

    function test_TransferInsufficientBalanceReverts() public {
        vm.prank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(WETH.InsufficientBalance.selector, 0, 1 ether)
        );
        weth.transfer(bob, 1 ether);
    }

    function test_TransferToZeroAddressReverts() public {
        vm.startPrank(alice);
        weth.deposit{value: 1 ether}();
        vm.expectRevert(WETH.TransferToZeroAddress.selector);
        weth.transfer(address(0), 1 ether);
        vm.stopPrank();
    }

    function test_ApproveAndTransferFrom() public {
        vm.startPrank(alice);
        weth.deposit{value: 6 ether}();
        vm.expectEmit(true, true, false, true, address(weth));
        emit Approval(alice, bob, 4 ether);
        assertTrue(weth.approve(bob, 4 ether));
        vm.stopPrank();

        assertEq(weth.allowance(alice, bob), 4 ether);

        vm.prank(bob);
        assertTrue(weth.transferFrom(alice, bob, 3 ether));

        assertEq(weth.balanceOf(alice), 3 ether);
        assertEq(weth.balanceOf(bob), 3 ether);
        assertEq(weth.allowance(alice, bob), 1 ether);
    }

    function test_TransferFromExceedingAllowanceReverts() public {
        vm.startPrank(alice);
        weth.deposit{value: 6 ether}();
        weth.approve(bob, 1 ether);
        vm.stopPrank();

        vm.prank(bob);
        vm.expectRevert(
            abi.encodeWithSelector(WETH.InsufficientAllowance.selector, 1 ether, 2 ether)
        );
        weth.transferFrom(alice, bob, 2 ether);
    }

    function test_InvariantTotalSupplyBackedByEth(uint256 a, uint256 b, uint256 w) public {
        a = bound(a, 1, 50 ether);
        b = bound(b, 1, 50 ether);
        w = bound(w, 0, a);

        vm.prank(alice);
        weth.deposit{value: a}();
        vm.prank(bob);
        weth.deposit{value: b}();
        if (w > 0) {
            vm.prank(alice);
            weth.withdraw(w);
        }

        // Every WETH in circulation is backed 1:1 by ETH held in the contract.
        assertEq(weth.totalSupply(), address(weth).balance);
        assertEq(weth.totalSupply(), weth.balanceOf(alice) + weth.balanceOf(bob));
    }
}
