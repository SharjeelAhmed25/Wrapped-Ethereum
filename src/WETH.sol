// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title WETH - Wrapped Ether
/// @notice ERC20 token backed 1:1 by native ETH. Deposit ETH to mint WETH,
///         withdraw to burn WETH and receive ETH back.
/// @dev No OpenZeppelin dependency; ERC20 logic is implemented from scratch.
contract WETH {
    string public constant name = "Wrapped Ether";
    string public constant symbol = "WETH";
    uint8 public constant decimals = 18;

    uint256 public totalSupply;
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    event Deposit(address indexed account, uint256 amount);
    event Withdrawal(address indexed account, uint256 amount);
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    error ZeroAmount();
    error InsufficientBalance(uint256 available, uint256 required);
    error InsufficientAllowance(uint256 available, uint256 required);
    error TransferToZeroAddress();
    error EthTransferFailed();

    /// @notice Deposit ETH and mint WETH 1:1 to the caller.
    function deposit() public payable {
        if (msg.value == 0) revert ZeroAmount();
        balanceOf[msg.sender] += msg.value;
        totalSupply += msg.value;
        emit Deposit(msg.sender, msg.value);
        emit Transfer(address(0), msg.sender, msg.value);
    }

    /// @notice Burn `amount` WETH from the caller and send the same amount of ETH back.
    function withdraw(uint256 amount) external {
        if (amount == 0) revert ZeroAmount();
        uint256 balance = balanceOf[msg.sender];
        if (balance < amount) revert InsufficientBalance(balance, amount);

        // Effects before interaction (checks-effects-interactions).
        balanceOf[msg.sender] = balance - amount;
        totalSupply -= amount;

        emit Withdrawal(msg.sender, amount);
        emit Transfer(msg.sender, address(0), amount);

        (bool success,) = msg.sender.call{value: amount}("");
        if (!success) revert EthTransferFailed();
    }

    /// @notice Sending ETH directly to the contract deposits it.
    receive() external payable {
        deposit();
    }

    /// @notice Any unknown call carrying ETH is treated as a deposit.
    fallback() external payable {
        deposit();
    }

    function transfer(address to, uint256 value) external returns (bool) {
        _transfer(msg.sender, to, value);
        return true;
    }

    function approve(address spender, uint256 value) external returns (bool) {
        if (spender == address(0)) revert TransferToZeroAddress();
        allowance[msg.sender][spender] = value;
        emit Approval(msg.sender, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) external returns (bool) {
        uint256 allowed = allowance[from][msg.sender];
        if (allowed != type(uint256).max) {
            if (allowed < value) revert InsufficientAllowance(allowed, value);
            allowance[from][msg.sender] = allowed - value;
        }
        _transfer(from, to, value);
        return true;
    }

    function _transfer(address from, address to, uint256 value) internal {
        if (to == address(0)) revert TransferToZeroAddress();
        uint256 balance = balanceOf[from];
        if (balance < value) revert InsufficientBalance(balance, value);
        balanceOf[from] = balance - value;
        balanceOf[to] += value;
        emit Transfer(from, to, value);
    }
}
